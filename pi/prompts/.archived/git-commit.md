---
description: Generate a commit message for current changes
---

Generate a proper commit message based on the current uncommitted project changes. Use this commit as pattern:

```
Refactor logic to use batch processing and improve error handling

- Replace the individual save operation with batch update method
- Add files cleanup on operation failure
- Track and remove failed records from content
- Update tests to reflect batch processing changes
...
```

Only if the changes can be defined in one line use this pattern:

```
Add job queue into policy statement to grant send-message, receive-message, and delete-message
```

**Guidelines**
- Don't do a deep review, just the uncommitted changes summary, be brief on the message.
- Don't do the commit by yourself, confirm the message with user before committing.
- Always also copy the message to the clipboard with `printf '%s' "<message>" | xclip -sel clip` (no trailing newline)
