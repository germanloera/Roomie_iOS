# Graph Report - Modifiers  (2026-11-28)

## Corpus Check
- 5 files · ~576 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 49 nodes · 64 edges · 6 communities (1 shown, 5 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `5b0a6710`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- ScreenConfig
- TabEnum
- SwiftUI
- InlineNavigationTitleModifier
- CardBackground
- TabTitleModifier

## God Nodes (most connected - your core abstractions)
1. `TabEnum` - 10 edges
2. `TabTitleModifier` - 8 edges
3. `ScreenConfig` - 8 edges
4. `InlineNavigationTitleModifier` - 6 edges
5. `CardBackground` - 5 edges
6. `TitleModifier` - 5 edges
7. `AppBackground` - 3 edges
8. `map` - 1 edges
9. `chat` - 1 edges
10. `notifications` - 1 edges

## Surprising Connections (you probably didn't know these)
- `TabTitleModifier` --references--> `ScreenConfig`  [EXTRACTED]
  TabTitleModifier.swift → TitleModifier.swift

## Import Cycles
- None detected.

## Communities (6 total, 5 thin omitted)

### Community 1 - "TabEnum"
Cohesion: 0.22
Nodes (8): TabEnum, chat, home, map, notifications, payments, profile, roomies

## Knowledge Gaps
- **7 isolated node(s):** `map`, `chat`, `notifications`, `profile`, `home` (+2 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 22 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **5 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TabTitleModifier` connect `TabTitleModifier` to `ScreenConfig`, `TabEnum`, `SwiftUI`?**
  _High betweenness centrality (0.435) - this node is a cross-community bridge._
- **What connects `map`, `chat`, `notifications` to the rest of the system?**
  _7 weakly-connected nodes found - possible missing edges._
- **Why does `TabEnum` connect `TabEnum` to `SwiftUI`, `TabTitleModifier`?**
  _High betweenness centrality (0.274) - this node is a cross-community bridge._
- **Why does `InlineNavigationTitleModifier` connect `InlineNavigationTitleModifier` to `SwiftUI`?**
  _High betweenness centrality (0.244) - this node is a cross-community bridge._