# pi coding agent (https://pi.dev/), installed from the upstream release
# binary via pkgs/pi.nix. Runtime state written by pi itself (auth.json,
# settings.json, models-store.json) stays unmanaged. models.json is the
# exception: it is user-authored provider config that pi only reads, so it
# is managed declaratively here.
{ pkgs, config, ... }:
let
  pi = import ../pkgs/pi.nix { inherit pkgs; };

  openRouterKeyFile = "${config.home.homeDirectory}/dotfiles/open-router-deepkseek-api-key.txt";

  # Self-hosted LLM gateway on the Mac. The Mac calls it on loopback; other
  # hosts reach it over WireGuard via the llm-proxy on the homelab server
  # (10.8.0.1:8081 -> Mac 10.8.0.3:8080). The gateway runs one model at a time
  # and swaps on demand, so every model below stays selectable. A swap to a
  # model on the R9700 takes 5 to 10 minutes, and the admin lock of the
  # gateway refuses a request for a different model (HTTP 409).
  piModels = {
    providers.mac = {
      baseUrl =
        if pkgs.stdenv.isDarwin then "http://127.0.0.1:8080/v1" else "http://10.8.0.1:8081/v1";
      api = "openai-completions";
      apiKey = "local";
      authHeader = true;
      compat = {
        supportsDeveloperRole = false;
        supportsReasoningEffort = false;
      };
      models = [
        # The four models on the Radeon R9700 eGPU (llm4 engine, since
        # 2026-12-12). contextWindow and maxTokens are the values of the
        # gateway (GET /v1/models: context_length, max_output_tokens). The
        # gateway takes reasoning_effort and changes it to the variables of
        # the chat template of each model; "none" turns the reasoning off. A
        # thinking level with the value null is one that the chat template of
        # the model does not have. The engine reads text only.
        {
          # Qwen4-35B-A3B abliterated, UD-Q4_K_XL. The default model of the
          # gateway: it is in memory after a gateway start. Template levels:
          # low, high, xhigh.
          id = "qwen4";
          name = "Qwen4 35B-A3B abliterated, 524k (self-hosted)";
          reasoning = true;
          compat.supportsReasoningEffort = true;
          thinkingLevelMap = {
            off = "none";
            minimal = null;
            low = "low";
            medium = null;
            high = "high";
            xhigh = "xhigh";
            max = null;
          };
          input = [ "text" ];
          contextWindow = 524288;
          maxTokens = 32768;
        }
        {
          # Qwen3.8-27B Ultimate Heretic Uncensored, i1-Q4_K_M (dense).
          # Template levels: low, medium, xhigh.
          id = "qwen38-27b";
          name = "Qwen3.8 27B Heretic, 262k (self-hosted)";
          reasoning = true;
          compat.supportsReasoningEffort = true;
          thinkingLevelMap = {
            off = "none";
            minimal = null;
            low = "low";
            medium = "medium";
            high = null;
            xhigh = "xhigh";
            max = null;
          };
          input = [ "text" ];
          contextWindow = 262144;
          maxTokens = 32768;
        }
        {
          # Inkling-2-Mini Heretic, NVFP4. Template levels: minimal, low,
          # medium, high, xhigh.
          id = "inkling2";
          name = "Inkling 2 Mini Heretic, 262k (self-hosted)";
          reasoning = true;
          compat.supportsReasoningEffort = true;
          thinkingLevelMap = {
            off = "none";
            minimal = "minimal";
            low = "low";
            medium = "medium";
            high = "high";
            xhigh = "xhigh";
            max = null;
          };
          input = [ "text" ];
          contextWindow = 262144;
          maxTokens = 32768;
        }
        {
          # Qwen3.8-Flash-Next MoE, Q2_0, SC117 abliterated, on the llm4 split
          # engine (R9700 VRAM + Mac CPU experts). Template levels: low,
          # medium, xhigh.
          id = "qwen-flash-next";
          name = "Qwen3.8-Flash-Next, split engine, 65k (self-hosted)";
          reasoning = true;
          compat.supportsReasoningEffort = true;
          thinkingLevelMap = {
            off = "none";
            minimal = null;
            low = "low";
            medium = "medium";
            high = null;
            xhigh = "xhigh";
            max = null;
          };
          input = [ "text" ];
          contextWindow = 65536;
          maxTokens = 32768;
        }
        {
          # The same Flash-Next model on Splash, on the Mac alone (no eGPU).
          # The fallback when the R9700 is not available. It takes
          # reasoning_effort (none, minimal, low, medium, high, xhigh, max).
          id = "qwen-flash-next-splash";
          name = "Qwen3.8-Flash-Next, Splash fallback, 262k (self-hosted)";
          reasoning = true;
          compat.supportsReasoningEffort = true;
          thinkingLevelMap = {
            off = "none";
            xhigh = "xhigh";
            max = "max";
          };
          input = [ "text" "image" ];
          contextWindow = 262144;
          maxTokens = 8192;
        }
        # The models below are MLX models of before 2026-12-12. The gateway
        # does not list them, but it loads one when a request names it.
        {
          # Ornith-1.5-35B-A3B MoE, MLX 6-bit. A reasoning model: each turn
          # opens with a <think> block. The Mac gateway allows 97535 tokens
          # (prompt + output) for this model in GPU memory (memory_budget.py)
          # and rejects more; 96000 makes pi compact first.
          id = "ornith-coder";
          name = "Ornith 1.5 35B 6-bit (self-hosted)";
          reasoning = true;
          contextWindow = 96000;
          maxTokens = 32768;
        }
        {
          id = "qwen-coder";
          name = "Qwen3-Coder 30B 4-bit (self-hosted)";
          reasoning = false;
          contextWindow = 75000; # gateway memory limit: 76422
          maxTokens = 65536;
        }
        {
          id = "qwen-coder-8bit";
          name = "Qwen3-Coder 30B 8-bit (self-hosted)";
          reasoning = false;
          contextWindow = 24000; # gateway memory limit: 24721
          maxTokens = 65536;
        }
      ];
    };

    providers.openrouter = {
      baseUrl = "https://openrouter.ai/api/v1";
      api = "openai-completions";
      apiKey = "!cat ${openRouterKeyFile}";
      models = [
        {
          id = "deepseek/deepseek-v4.1-flash";
          compat.openRouterRouting.ignore = [ "together" ];
          name = "DeepSeek V4.1 Flash";
          reasoning = true;
          input = [ "text" "image" ];
          contextWindow = 1048576;
          maxTokens = 384000;
          cost = {
            input = 0.15;
            output = 0.6;
            cacheRead = 0.003;
            cacheWrite = 0;
          };
        }
      ];
    };
  };
in
{
  home.packages = [ pi ];
  home.file.".pi/agent/models.json".text = builtins.toJSON piModels;
}
