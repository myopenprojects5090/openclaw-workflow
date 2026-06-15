import { spawnSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { Server } from "@modelcontextprotocol/sdk/server/index.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
} from "@modelcontextprotocol/sdk/types.js";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const bridgeRoot = path.resolve(__dirname, "..");
const projectRoot = path.resolve(bridgeRoot, "..", "..");
const runnerPath = path.join(projectRoot, "run-opencode-container.ps1");
const dockerfilePath = path.join(projectRoot, "docker", "opencode", "Dockerfile");
const dockerContextPath = path.join(projectRoot, "docker", "opencode");
const workspacesRoot = path.join(projectRoot, "agent-workspaces");
const defaultTimeoutMs = Number(process.env.OPENCODE_BRIDGE_TIMEOUT_MS || 900000);
const dockerBin = "C:\\Program Files\\Docker\\Docker\\resources\\bin";
const imageName = "local-opencode-executor:1.17.6";
const defaultModel = "lmstudio/qwen3.6-27b-uncensored-heretic-v2-native-mtp-preserved@q6_k";

const server = new Server(
  {
    name: "opencode-container-bridge",
    version: "0.1.0",
  },
  {
    capabilities: {
      tools: {},
    },
  },
);

function fail(message) {
  throw new Error(message);
}

function assertProjectName(project) {
  if (typeof project !== "string" || project.trim() !== project) {
    fail("project must be a trimmed string");
  }
  if (!/^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$/.test(project)) {
    fail("project must be 1-80 chars using letters, numbers, dot, dash, or underscore");
  }
  const workspace = path.resolve(workspacesRoot, project);
  const relative = path.relative(workspacesRoot, workspace);
  if (relative.startsWith("..") || path.isAbsolute(relative)) {
    fail("project resolves outside the agent-workspaces directory");
  }
  if (!existsSync(workspace)) {
    fail(`workspace does not exist: ${workspace}`);
  }
  return project;
}

function assertPromptFile(promptFile) {
  if (promptFile === undefined || promptFile === null) {
    return null;
  }
  if (typeof promptFile !== "string" || promptFile.trim() !== promptFile || promptFile.length === 0) {
    fail("prompt_file must be a non-empty trimmed relative path");
  }
  if (path.isAbsolute(promptFile) || promptFile.includes("..")) {
    fail("prompt_file must be relative to the project workspace and must not contain '..'");
  }
  return promptFile;
}

function assertMessage(message) {
  if (message === undefined || message === null) {
    return null;
  }
  if (typeof message !== "string" || message.trim().length === 0) {
    fail("message must be a non-empty string when provided");
  }
  if (message.length > 24000) {
    fail("message is too large for the bridge; save it as a prompt file instead");
  }
  return message;
}

function assertTimeout(timeoutSeconds) {
  if (timeoutSeconds === undefined || timeoutSeconds === null) {
    return defaultTimeoutMs;
  }
  if (!Number.isInteger(timeoutSeconds) || timeoutSeconds < 30 || timeoutSeconds > 3600) {
    fail("timeout_seconds must be an integer from 30 to 3600");
  }
  return timeoutSeconds * 1000;
}

function assertBoolean(value, name) {
  if (value === undefined || value === null) {
    return false;
  }
  if (typeof value !== "boolean") {
    fail(`${name} must be a boolean`);
  }
  return value;
}

function buildChildEnv() {
  const inheritedPath = process.env.Path || process.env.PATH || "";
  const childPath = inheritedPath.includes(dockerBin)
    ? inheritedPath
    : `${dockerBin};${inheritedPath}`;
  return {
    ...process.env,
    HOME: process.env.HOME || process.env.USERPROFILE || "C:\\Users\\Jack",
    Path: childPath,
    PATH: childPath,
    OPENCLAW_OPENCODE_BRIDGE: "1",
  };
}

function runDocker(args, timeoutMs) {
  const startedAt = Date.now();
  const env = buildChildEnv();
  const dockerPreflight = spawnSync(
    "docker",
    ["image", "inspect", imageName],
    {
      cwd: projectRoot,
      windowsHide: true,
      encoding: "utf8",
      timeout: 30000,
      env,
    },
  );

  let stdout = "";
  let stderr = "";
  let code = 0;

  const runStep = (stepArgs, stepTimeoutMs = timeoutMs) => {
    const result = spawnSync("docker", stepArgs, {
      cwd: projectRoot,
      windowsHide: true,
      encoding: "utf8",
      timeout: stepTimeoutMs,
      env,
    });
    stdout += result.stdout || "";
    stderr += result.stderr || "";
    if (result.error) {
      stderr = `${stderr}\n${result.error.message}`;
    }
    if (result.signal) {
      stderr = `${stderr}\nTerminated by signal: ${result.signal}`;
    }
    code = result.status ?? -1;
    return code === 0;
  };

  if (args.buildImage) {
    runStep(["build", "-t", imageName, "-f", dockerfilePath, dockerContextPath], Math.min(timeoutMs, 300000));
  }

  if (code === 0) {
    const inspect = spawnSync("docker", ["image", "inspect", imageName], {
      cwd: projectRoot,
      windowsHide: true,
      encoding: "utf8",
      timeout: 30000,
      env,
    });
    if ((inspect.status ?? -1) !== 0) {
      code = 1;
      stderr += `\nDocker image not found: ${imageName}. Build it first with build_image=true.`;
    }
  }

  if (code === 0) {
    const dockerRunArgs = [
      "run",
      "--rm",
      "--cpus",
      "2.0",
      "--memory",
      "4g",
      "--pids-limit",
      "256",
      "--security-opt",
      "no-new-privileges:true",
      "--cap-drop",
      "ALL",
      "--read-only",
      "--tmpfs",
      "/tmp:rw,nosuid,nodev,size=512m",
      "--tmpfs",
      "/home/opencode:rw,nosuid,nodev,size=512m,uid=10001,gid=10001,mode=700",
      "--add-host",
      "host.docker.internal:host-gateway",
      "-v",
      `${args.workspace}:/workspace`,
      "-w",
      "/workspace",
      imageName,
      "run",
      "--model",
      defaultModel,
      "--format",
      "json",
      args.message,
    ];
    runStep(dockerRunArgs);
  }

  if (code === 0 && !stdout.trim() && !stderr.trim()) {
    code = 1;
    stderr = `${stderr}\nDocker executor exited with code 0 but produced no output; treating this as a failed execution.`;
  }

  return {
    code,
    stdout,
    stderr,
    elapsedMs: Date.now() - startedAt,
    dockerPreflightCode: dockerPreflight.status ?? -1,
    dockerPreflightError: dockerPreflight.error?.message || "",
  };
}

function redactArgs(args) {
  return {
    project: args.project,
    buildImage: args.buildImage,
    workspace: args.workspace,
    message: `[redacted ${args.message.length} chars]`,
  };
}

function runPowerShell(_args, _timeoutMs) {
  throw new Error("PowerShell runner is disabled; bridge uses direct Docker execution.");
}

/*
  const result = spawnSync(
    powershell,
    ["-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", toPowerShellCommand(args)],
    {
      cwd: projectRoot,
      windowsHide: true,
      encoding: "utf8",
      timeout: timeoutMs,
      env: {
        ...process.env,
        Path: childPath,
        PATH: childPath,
        OPENCLAW_OPENCODE_BRIDGE: "1",
      },
    },
  );

  let stderr = result.stderr || "";
  if (result.error) {
    stderr = `${stderr}\n${result.error.message}`;
  }
  if (result.signal) {
    stderr = `${stderr}\nTerminated by signal: ${result.signal}`;
  }
  let code = result.status ?? -1;
  if (code === 0 && !(result.stdout || "").trim() && !(result.stderr || "").trim()) {
    code = 1;
    stderr = `${stderr}\nRunner exited with code 0 but produced no output; treating this as a failed execution. Check MCP environment variables.`;
  }

  return {
    code,
    stdout: result.stdout || "",
    stderr,
    elapsedMs: Date.now() - startedAt,
    dockerPreflightCode: dockerPreflight.status ?? -1,
    dockerPreflightError: dockerPreflight.error?.message || "",
    powershellPreflightCode: powershellPreflight.status ?? -1,
    powershellPreflightStdout: powershellPreflight.stdout || "",
    powershellPreflightStderr: powershellPreflight.stderr || "",
    powershellPreflightError: powershellPreflight.error?.message || "",
  };
}

*/

function psQuote(value) {
  return `'${String(value).replaceAll("'", "''")}'`;
}

function toPowerShellCommand(args) {
  const quotedArgs = args.map((arg) => (arg.startsWith("-") ? arg : psQuote(arg)));
  return `& ${psQuote(runnerPath)} ${quotedArgs.join(" ")}`;
}

function redactPowerShellCommand(args) {
  return toPowerShellCommand(redactArgs(args));
}

server.setRequestHandler(ListToolsRequestSchema, async () => ({
  tools: [
    {
      name: "run_opencode_container",
      description:
        "Run one prompt through the hardened OpenCode Docker executor. The tool can only target existing workspaces under agent-workspaces.",
      inputSchema: {
        type: "object",
        additionalProperties: false,
        properties: {
          project: {
            type: "string",
            description: "Existing workspace name under agent-workspaces.",
          },
          prompt_file: {
            type: "string",
            description: "Optional prompt path relative to the project workspace, such as prompts/001_task.md.",
          },
          message: {
            type: "string",
            description: "Optional direct prompt. Prefer prompt_file for substantial tasks.",
          },
          timeout_seconds: {
            type: "integer",
            minimum: 30,
            maximum: 3600,
            description: "Optional execution timeout. Defaults to 900 seconds.",
          },
          build_image: {
            type: "boolean",
            description: "When true, rebuild or refresh the cached hardened Docker image before running.",
          },
        },
        required: ["project"],
      },
    },
  ],
}));

server.setRequestHandler(CallToolRequestSchema, async (request) => {
  const { name, arguments: input = {} } = request.params;
  if (name !== "run_opencode_container") {
    fail(`unknown tool: ${name}`);
  }
  if (!existsSync(runnerPath)) {
    fail(`runner not found: ${runnerPath}`);
  }

  const project = assertProjectName(input.project);
  const promptFile = assertPromptFile(input.prompt_file);
  const message = assertMessage(input.message);
  const timeoutMs = assertTimeout(input.timeout_seconds);
  const buildImage = assertBoolean(input.build_image, "build_image");

  if ((promptFile && message) || (!promptFile && !message)) {
    fail("provide exactly one of prompt_file or message");
  }

  const workspace = path.resolve(workspacesRoot, project);
  const resolvedMessage = promptFile
    ? readFileSync(path.resolve(workspace, promptFile), "utf8")
    : message;

  const args = {
    project,
    buildImage,
    workspace,
    message: resolvedMessage,
  };
  const result = runDocker(args, timeoutMs);
  const output = [
    `exit_code: ${result.code}`,
    `elapsed_ms: ${result.elapsedMs}`,
    `runner: direct-docker`,
    `runner_cwd: ${projectRoot}`,
    `runner_args: ${JSON.stringify(redactArgs(args))}`,
    `docker_preflight_code: ${result.dockerPreflightCode}`,
    `docker_preflight_error: ${result.dockerPreflightError}`,
    "stdout:",
    result.stdout.trimEnd(),
    "stderr:",
    result.stderr.trimEnd(),
  ].join("\n");

  return {
    isError: result.code !== 0,
    content: [
      {
        type: "text",
        text: output,
      },
    ],
  };
});

await server.connect(new StdioServerTransport());
