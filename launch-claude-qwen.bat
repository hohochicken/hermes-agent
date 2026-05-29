@echo off
cd /d F:\hermes-agent
set ANTHROPIC_MODEL=qwen3.7-max[1m]
set ANTHROPIC_DEFAULT_OPUS_MODEL=qwen3.7-max[1m]
set ANTHROPIC_DEFAULT_SONNET_MODEL=qwen3.7-max[1m]
set ANTHROPIC_DEFAULT_HAIKU_MODEL=qwen3.7-max[1m]
set CLAUDE_CODE_SUBAGENT_MODEL=qwen3.7-max[1m]
set CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
set CLAUDE_CODE_DISABLE_NONSTREAMING_FALLBACK=1
set CLAUDE_CODE_EFFORT_LEVEL=max
claude "Reasoning effort is set to xhigh. Please think carefully through the task, validate key assumptions, consider plausible alternatives, and prioritize correctness, consistency, and clarity in the final answer." --dangerously-skip-permissions
