# Design philosophy

## Focus on UX
Usability is top priority. Don't make users do unnecessary work.
## Customizable
- Hierarchical configuration (global, board, post) with default
- Policies can be swapped by naming a class in config (selector/remover pruners).
- Site-specific HTML goes in custom partial slots (`render_custom_partial`), not core templates.
- Post options are modules added to a single post (`Post::Extension::Sage`). Keep core methods small enough that an option can override one step.
## Each object does one job
Plain Rails, plus a form object (`PostForm`), components, presenters, and small tested POROs in `app/lib`. Put behavior on the model it belongs to.
## Database integrity
- NOT NULL foreign keys with constraints, unique indexes for invariants, and cascading deletes. 
## Security
- Check untrusted input (remote images) before fetching it.
## Light stack
Everything runs in one process: jobs run in-process and files are stored on local disk. Be cautious with dependencies and drop ones that get in the way.
- Don't copy third-party code into the repo if upstream is maintained. We would own its upkeep and stop getting its fixes. Work with the dependency as released.
- Prefer upgrading a dependency to a local workaround for its bug.
