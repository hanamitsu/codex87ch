"""Codex -> mlx server compatibility fix.

Codex sends `developer`-role items inside the Responses API `input` list.
mlx_lm.server only accepts a single system message at the very beginning,
so we fold developer/system items into `instructions` (which the
chat-completions bridge turns into the leading system message).
"""

from litellm.integrations.custom_logger import CustomLogger


def _extract_text(content):
    if isinstance(content, str):
        return content
    texts = []
    if isinstance(content, list):
        for part in content:
            if isinstance(part, dict):
                t = part.get("text")
                if t:
                    texts.append(t)
    return "\n".join(texts)


class CodexDeveloperRoleFix(CustomLogger):
    async def async_pre_call_hook(self, user_api_key_dict, cache, data, call_type):
        if call_type not in ("aresponses", "responses"):
            return data
        inp = data.get("input")
        if not isinstance(inp, list):
            return data

        dev_texts, rest = [], []
        for item in inp:
            if isinstance(item, dict) and item.get("role") in ("developer", "system"):
                text = _extract_text(item.get("content"))
                if text:
                    dev_texts.append(text)
            else:
                rest.append(item)

        if dev_texts:
            instructions = data.get("instructions") or ""
            data["instructions"] = "\n\n".join(
                [t for t in [instructions, *dev_texts] if t]
            )
            data["input"] = rest
        return data


proxy_handler_instance = CodexDeveloperRoleFix()
