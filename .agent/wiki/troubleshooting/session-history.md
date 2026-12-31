---
type: Troubleshooting
title: Session History
description: Querying and searching past OpenCode conversations from SQLite database
tags: [troubleshooting, opencode, history, sqlite, session]
---

# Session History

OpenCode stores session data in SQLite format at:

| Location | Purpose |
|----------|---------|
| `~/.local/share/opencode/opencode.db` | Message content and conversation history |
| `~/.local/state/opencode/prompt-history.jsonl` | User prompt history |
| `~/.local/share/opencode/log/opencode.log` | Application logs |

## Prerequisites

```bash
sudo dnf install sqlite
```

## List Recent Sessions

```bash
sqlite3 ~/.local/share/opencode/opencode.db \
  "SELECT slug, title, datetime(time_created/1000, 'unixepoch') 
   FROM session 
   ORDER BY time_created DESC 
   LIMIT 10;"
```

## Get Conversation from Specific Session

```bash
# Get session ID first
sqlite3 ~/.local/share/opencode/opencode.db \
  "SELECT id FROM session WHERE slug='SESSION_SLUG';"

# Then get messages
sqlite3 ~/.local/share/opencode/opencode.db \
  "SELECT json_extract(data, '$.text') 
   FROM part 
   WHERE session_id='SESSION_ID' 
   AND json_extract(data, '$.type')='text';"
```

## Search by Content

```bash
# Search for TPM2 discussions
sqlite3 ~/.local/share/opencode/opencode.db \
  "SELECT s.slug, s.title 
   FROM session s 
   JOIN message m ON s.id = m.session_id 
   JOIN part p ON m.id = p.message_id 
   WHERE json_extract(p.data, '$.text') LIKE '%TPM2%' 
   GROUP BY s.id;"
```

## Database Schema

```bash
sqlite3 ~/.local/share/opencode/opencode.db ".tables"
```

Key tables:
- `session` - Session metadata
- `message` - Message headers
- `part` - Message content (text, reasoning, tool calls)

## OKF Wiki

This wiki itself is searchable using standard tools:

```bash
# Search by content
rg "TPM2" .agent/wiki/

# Search by type (OKF frontmatter)
rg "^type: Troubleshooting" .agent/wiki/

# Search by tag
rg "tags:.*\btooling\b" .agent/wiki/

# List all concepts
find .agent/wiki -name "*.md" -not -name "index.md" -not -name "log.md"
```

## References

- [Open Knowledge Format Spec](https://github.com/GoogleCloudPlatform/open-knowledge-format/blob/main/SPEC.md)
