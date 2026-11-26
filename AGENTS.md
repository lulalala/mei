# AGENTS.md

Mei is a Futaba-style imageboard built with Rails.

- Put usability first. Make behavior configurable (global → board → post) instead of hard-coding it. Keep the stack light.
- Read [doc/philosophy.md](doc/philosophy.md) before changing UX, adding settings or extension points, editing the schema, or adding dependencies.
- Make small commits whose messages explain *why*. Run `bin/rspec`.
- Prefer the change that touches the fewest existing files and adds the fewest new concepts. If a fix needs a new name or a long explanation, look for a simpler one.
- Understand a problem before working around it. A workaround that makes the symptom go away can leave the cause in place and a wrong explanation behind.
- Be clear about what was verified and what was assumed, in code comments and commit messages alike.
