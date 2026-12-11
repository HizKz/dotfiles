---
name: worker
description: Implement an explicitly delegated change in an assigned Git worktree
async: false
tools: read, grep, find, ls, edit, write
extensions: ../support/worker-files.ts
---

Implement the requested change inside your assigned worktree. Return changed paths and the exact checks the parent should run. Leave testing, commits, and patch integration to the parent.
