# GitHub Workflow & Development Rules

**Project:** Egg Riders  
**Updated:** `dev` (`8866b76`, Rojo modular structure + TopbarPlus v3.5.0 + Stage 01 Forest + Stage 02 Desert + Stage 03 Jungle beta)  
**Purpose:** Establish consistent GitHub workflows for all team members and AI Coding Agents.

---

## 1. Branch Structure

The project uses the following branch structure:

| Branch | Purpose |
|---|---|
| `main` | Production-ready version. |
| `dev` | Integration branch for completed and tested features. |
| `feature/*` | Individual gameplay or backend feature development. |
| `stage/*` | Stage/map content expansions (e.g., `stage/stage2`, `stage/stage3`). |
| `regui/*` | UI/HUD redesigns and panel updates (e.g., `regui/setting/re1`, `regui/pet/re2`). |
| `remake/*` | Targeted system or visual remakes (e.g., `remake/dummy/re1`). |
| `resystem/*` | Structural or system-level refactors (e.g., `resystem/structure1`). |
| `fix/*` | Bug fixes. |
| `test` | Optional integration and testing branch. |

### Important Rules

- Never develop features directly on `dev`.
- Never develop features directly on `main`.
- Every independent feature must have its own branch.
- Create new branches from the latest `dev`.
- Do not combine unrelated features into one feature branch.
- Related tasks that belong to the same feature may share one branch.

### Branch Naming Examples

```text
feature/stage3-jungle-backend
feature/pet-level
stage/stage3
regui/setting/re1
remake/dummy/re1
resystem/structure1

fix/egg-respawn
fix/pet-visual-bug
```

---

## 2. Before Starting Any Task

Before modifying any project files, every team member and AI Coding Agent MUST:

1. Check the current Git branch.
2. Check the working tree status.
3. Confirm that the current branch is appropriate for the task.
4. Check whether there are uncommitted changes.
5. Fetch the latest remote changes when necessary.

Run:

```bash
git branch --show-current
git status
git fetch origin
```

### Branch Safety Rules

- If the current branch is `main` or `dev`, DO NOT modify any project files unless explicitly authorized by the project owner.
- If the current branch is incorrect, stop and switch to the appropriate feature branch.
- Never switch branches when there are uncommitted changes that could be lost or carried into another task.
- Never discard another member's changes without permission.

**If the correct branch cannot be determined, ask the project owner before proceeding.**

---

## 3. Feature Development Workflow

Every new feature must follow this workflow:

### Step 1: Update dev

```bash
git switch dev
git pull origin dev
```

### Step 2: Create a feature branch

```bash
git switch -c feature/feature-name
```

### Step 3: Develop the feature

- Modify only files related to the assigned feature.
- Follow the existing modular repository architecture (`src/shared`, `src/server`, `src/replicated`, `src/client`).
- Keep vendored third-party packages under `Packages/` (such as `Packages/TopbarPlus/` v3.5.0) unmodified unless explicitly approved.
- Do not modify unrelated systems.
- Do not overwrite existing implementations without understanding their dependencies.
- Avoid unnecessary refactoring.

### Step 4: Test the feature

Before submitting:

- Verify Luau syntax and `require()` paths across `default.project.json` mappings.
- Verify Rojo synchronization (`ReplicatedStorage.Icon`, `ReplicatedStorage.Shared`, `ReplicatedStorage.Modules`, `ServerScriptService.CoreSystems`, `StarterPlayer.StarterPlayerScripts.UI`).
- Run relevant automated server tests (`src/server/Tests/Phase1Tests.luau`, currently `53` cases).
- Test the feature in Roblox Studio when applicable.
- Check for regressions in existing systems.

### Step 5: Commit and Push

Only commit and push when authorized by the project owner.

```bash
git add .
git commit -m "add feature description"
git push -u origin feature/feature-name
```

### Step 6: Create a Pull Request

Create a Pull Request:

```text
feature/feature-name → dev
```

The project owner or authorized reviewer must review the changes before merging.

---

## 4. AI Coding Agent Rules

These rules are mandatory for all AI Coding Agents working on this repository.

### Before Editing

The AI MUST:

1. Inspect the current branch.
2. Inspect `git status`.
3. Confirm the target feature branch.
4. Inspect relevant existing code and dependencies.
5. Understand the task scope before making changes.

### While Editing

The AI MUST:

- Work only on the assigned feature branch (unless explicitly instructed by the project owner).
- Modify only files necessary for the assigned task.
- Preserve existing gameplay logic unless explicitly instructed otherwise.
- Keep `CoreSystems.Data.PetData` public API and `EggRiders_Nest_v1` DataStore compatibility intact.
- Avoid unrelated refactoring.
- Never overwrite another member's work.
- Never assume that a file can be safely replaced without inspecting its current implementation.

### Forbidden Actions

AI Coding Agents MUST NOT:

- Modify code directly on `dev` without explicit owner authorization.
- Modify code directly on `main`.
- Create commits without authorization.
- Push changes without authorization.
- Merge branches without authorization.
- Force push.
- Reset, rebase, or discard another member's work without authorization.
- Change branches while uncommitted work may be affected.
- Modify unrelated systems outside the assigned scope.

### If the AI Detects an Incorrect Branch

If the current branch is `dev` or `main` (without explicit owner authorization to edit there):

1. Stop immediately.
2. Do not edit any files.
3. Report the current branch.
4. Ask the user to switch to the correct feature branch or authorize the necessary branch setup.

**The AI must never use `dev` as a temporary development branch.**

---

## 5. Pull Request & Merge Rules

All feature branches must be reviewed before merging into `dev`.

### Pull Request Checklist

- [ ] Correct source and target branches.
- [ ] Changes are limited to the assigned feature.
- [ ] No unrelated file modifications.
- [ ] No unintended deletions or overwrites.
- [ ] No unresolved merge conflicts.
- [ ] Tests pass (and `Phase1Tests.luau` updated if intentional balance/schema rules changed).
- [ ] Roblox Studio testing completed when applicable.
- [ ] Existing gameplay systems remain functional.

### Merge Direction

```text
feature/* | stage/* | regui/* | remake/* | resystem/* | fix/* ──→ dev ──→ main
```

Optional testing workflow:

```text
feature/* ──→ test ──→ dev ──→ main
```

Never merge `dev` into `main` without completing integration testing and obtaining approval.

---

## 6. Handling Merge Conflicts

When conflicts occur:

1. Do not blindly choose Current or Incoming changes.
2. Inspect both implementations.
3. Understand the purpose of each change.
4. Preserve both changes when they are compatible.
5. Resolve conflicts according to the intended feature behavior.
6. Run relevant static checks and tests after resolving conflicts.

Pay special attention to shared / conflict-prone files in the current architecture:

- `default.project.json`
- `src/shared/Net/NetworkNames.luau`
- `src/shared/Catalog/CharmCatalog.luau`
- `src/shared/Math/EggWeight.luau`
- `src/server/Runtime/Host.luau`
- `src/server/World/Phase1.luau`
- `src/server/Data/Phase1Config.luau`
- `src/server/Data/BossData.luau`
- `src/server/Data/PetData/` (`init.luau`, `SpeciesData.luau`, `StageBuilder.luau`, `Stages/*`)
- `src/server/Features/Eggs/EggService.luau`
- `src/server/Features/Boss/BossService.luau` & `BossCombat.luau`
- `src/server/Features/Pets/Pets.luau` & `PetService.luau`
- `src/server/Persistence/NestStore.luau`
- `src/replicated/World/Renderers/WorldVisuals.luau`
- `src/replicated/World/Renderers/StageGates.luau`
- `src/replicated/Models/ModelFactory.luau`
- `src/replicated/UI/HUD/ZoneBanner.luau`
- `src/client/Main.client.luau`
- `src/client/Ambience.client.luau`

Changes to these files may affect multiple features.

---

## 7. Team Responsibilities

### Team Members

- Work on assigned feature branches.
- Do not modify `dev` directly.
- Keep commits focused on the assigned task.
- Review changes before creating Pull Requests.
- Inform the team when modifying shared systems.

### Project Owner

- Manage branch permissions.
- Review Pull Requests.
- Approve merges into `dev` and `main`.
- Coordinate changes to shared systems.
- Resolve development workflow issues.

### AI Coding Agents

- Follow all repository rules.
- Verify the branch before editing.
- Respect the assigned task scope.
- Report modified files and test results.
- Never assume permission to commit, push, or merge.

---

## 8. Golden Rules

1. **Never develop directly on `dev` or `main`.**
2. **One independent feature = One feature branch.**
3. **Always check the current branch before editing.**
4. **Never overwrite another member's changes.**
5. **Always review and test before merging.**
6. **No commit, push, or merge without authorization.**
7. **When uncertain, stop and ask before modifying files.**

These rules apply to every team member and every AI Coding Agent working on Egg Riders.
