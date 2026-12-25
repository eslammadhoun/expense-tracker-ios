---
paths:
  - "**/*.swift"
---
# Engineering principles

Simple code comes first. Use a principle to solve a problem you can name, not to look professional.

- **Separation of concerns**: a type has one job you can say in one sentence without "and". Screens show state and pass
  on taps. State that changes over time or can fail belongs in an `@Observable` model, not in the view.
- **Readability**: names say what something is for. Look again at a file over 200 lines or a function over 40: does it
  do two jobs? Length alone is not a reason to split.
- **No duplicated rules**: each business rule and number lives in one place. Similar-looking code with different reasons
  to change may stay separate.
- **Testability**: every failure the user can see has a test. If a test needs the screen, real time or luck, move the
  logic out or pass the dependency in.
- **Maintainability**: write down decisions that are not obvious from the code, and why. Delete unused code.
- **Extensibility**: design for the features in `docs/02-requirements.md`, not for imagined ones. A new feature should
  mostly add files. If it means editing many old ones, say so in the plan.
- **SOLID**: single responsibility and passing dependencies in apply everywhere. The rest matter only where there are
  protocols: keep them small, and let every implementation behave the way callers expect.
- **Design patterns**: name the problem before the pattern. Prefer what Swift and SwiftUI already provide.
