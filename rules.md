# Peace Channel — Engineering Rules & Development Guidelines

> **Mandatory Reference:** Before starting any implementation task, feature build, or refactoring in this repository, review and adhere strictly to these rules.

---

## 1. Clean, Modular, and Readable Code
* **Readability First:** Code must be immediately understandable to any future software engineer joining the project. Write expressive identifiers, avoid cryptic abbreviations, and keep functions focused and concise.
* **Single Responsibility & Modularity:** Each class, widget, controller, repository, and service must have a single, well-defined purpose. Deconstruct complex widgets into small, reusable sub-widgets.
* **Separation of Concerns:** Keep presentation (UI widgets), business logic/state management, and data access (repositories/services) strictly decoupled. Never embed direct Firebase or API calls inside UI widget build methods.
* **Balanced & Meaningful Comments:**
  * Do not clutter code with obvious comments (e.g., `// build method`).
  * Always document complex business rules, edge cases, model mappings, and architectural intent.
  * Explain *why* a particular approach was chosen, especially for workarounds, offline handling, or specific state transitions.

---

## 2. Strict Dependency Management & Plan Adherence
* **Zero Unnecessary Dependencies:** Never install external packages, plugins, or third-party libraries unless explicitly planned, discussed, or approved. Keep the dependency tree lean and auditable.
* **Fidelity to Architecture & PRD:** Strictly adhere to the agreed Project Requirements Document (PRD), system architecture, and phase roadmaps. Do not improvise features, change designs, or re-architect flows outside the approved scope.
* **Step-by-Step Execution:** Follow the ordered sequence of deliverables agreed upon. Complete and verify each layer before proceeding to the next.

---

## 3. Architecture & Directory Organization
* **Feature-First Structure:** Organize code by business feature domain (`features/<feature_name>/`) rather than grouping all files by technical type across the app.
* **Shared & Core Boundaries:**
  * `core/`: Framework-agnostic utilities, network/Firebase clients, global themes, errors, and base configurations.
  * `shared/`: Generic UI components, reusable widgets (buttons, text fields, cards, custom app bars), and universal models.
  * `features/<feature>/`: Subdivided cleanly into `models/`, `services/` (or `repositories/`), `controllers/` (state), and `views/` (screens and components).
* **Consistent File Naming:** Use standard Flutter `lowercase_with_underscores` naming conventions across all files and directories (e.g., `event_card.dart`, `auth_repository.dart`).

---

## 4. Robustness & Offline Resilience
* **Network & Offline Awareness:** Since this application serves field animators and coordinators across Nagaland and Northeast India, designs must gracefully handle weak or nonexistent network connectivity.
* **Error & State Handling:** Every view must account for all essential UI states:
  * Loading state (skeletons or progress indicators)
  * Success / populated state
  * Empty state (informative visual prompts)
  * Error state (actionable error messages with retry capabilities)
* **Form Validation & User Feedback:** Validate inputs thoroughly on the client side with clear, accessible feedback. Never leave users on an uninformative blank screen or frozen UI during asynchronous tasks.

---

## 5. Icons, SVGs, and Image Assets
* **No Screenshot-Cropped Icons:** Never extract, crop, or trace icons from screenshots. For any icon, always search the web to identify the right icon and use a relevant icon package (e.g., `hugeicons`, Material Icons, or another approved package).
* **SVGs & Images Require Confirmation + Web Search:** If any SVG or image asset is needed, ask the user first, perform a web search to source/verify it, and only then take action to add or integrate it.

---

## 6. Pre-Task Checklist
Before executing any task:
1. [ ] Have I checked this `rules.md` file?
2. [ ] Does this task map directly to the PRD and current milestone?
3. [ ] Are any new dependencies strictly required and pre-approved?
4. [ ] Are all icons sourced from an icon package (never screenshot crops), and any needed SVGs/images confirmed with the user after a web search?
5. [ ] Is the folder and file placement aligned with the modular architecture?
6. [ ] Is the code documented appropriately for future maintainers?
