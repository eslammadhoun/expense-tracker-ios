---
paths:
  - "**/*.swift"
---
# Architecture

- Feature-first: code lives in `Features/<Name>/`. Move code to a shared folder only when a second feature uses it.
- Start with a view and, where there is logic, an `@Observable` model. Split into Presentation / Domain / Data only
  when the feature's complexity justifies it, and say why in the plan.
- When layers exist, dependencies point inward: Domain imports neither SwiftUI nor networking or persistence code.
- Views render state and forward actions. Business logic, networking and persistence stay out of `body`.
- Features don't reach into each other's internals.
- Add a protocol at a real boundary (network, storage, clock) or for a second implementation, not for every type.
- Inject dependencies through initializers. Avoid singletons and global mutable state.
- Map DTOs to app models where the API shape differs from what the app needs.
- Tokens and credentials go in Keychain, never in UserDefaults, logs or source.
