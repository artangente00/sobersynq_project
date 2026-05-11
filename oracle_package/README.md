# SOBERSYNQ Oracle Package (Celion)

This package matches the SOBERSYNQ Oracle specification from the Dec 4, 2025 email. It is ready for Anne/dev to wire into the app and API.

Contents
- oracle_config.yaml: Triggers, escalation levels (1–4), archetypes, wearable triggers, and the response library (A–H, crisis, wearables).
- assistant/system_prompt.txt: System message for Assistants/OpenAI calls (Celion voice, override mode, crisis protocol).
- training/*.jsonl: Category-specific training/eval samples (relapse risk, craving, disconnection, apathy, identity collapse, shame, loneliness, panic, crisis, wearable).

Usage pointers
- Detection: Map user text to escalation level using oracle_config.yaml triggers; level >=2 = Override Mode; level 4 = Crisis protocol.
- Response generation: Either pull from oracle_config.yaml.responses by category/level or use assistant/system_prompt.txt + user message to generate live.
- Structure: Override Mode uses Truth Mirror -> Pattern Interception -> Ritual/Timeline Anchor -> Closing Validation. Crisis responses validate, slow breath, anchor phrase, and direct to live crisis support.
- Tone: Direct, compassionate, spiritually precise; always include a grounding action; never generic therapy cliches.

Files are ASCII-safe and can be imported directly. Update or extend responses as needed. Use training JSONL sets for fine-tuning or regression testing.***
