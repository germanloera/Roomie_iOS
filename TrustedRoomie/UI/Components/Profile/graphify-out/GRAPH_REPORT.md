# Graph Report - Profile  (2026-11-30)

## Corpus Check
- 7 files · ~1,780 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 60 nodes · 86 edges · 10 communities (1 shown, 9 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f39a2ec4`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- ProfileIsLeaseHolderInAddress
- UserCard
- ProfileReviewsSection
- ProfileCurrentAddress
- ApartmentItem
- ProfilePublishPlaceItem
- View
- ApartmentHistoryItem
- ProfileHistory
- SwiftUI

## God Nodes (most connected - your core abstractions)
1. `ProfileIsLeaseHolderInAddress` - 10 edges
2. `UserCard` - 8 edges
3. `ApartmentHistoryItem` - 7 edges
4. `ProfileHistory` - 7 edges
5. `ApartmentItem` - 7 edges
6. `ProfilePublishPlaceItem` - 7 edges
7. `ProfileReviewsSection` - 7 edges
8. `ProfileCurrentAddress` - 6 edges
9. `ProfileContactSection` - 4 edges
10. `.body` - 2 edges

## Surprising Connections (you probably didn't know these)
- `ProfileCurrentAddress` --implements--> `View`  [EXTRACTED]
  ProfileCurrentAddress.swift →   _Bridges community 6 → community 3_
- `ApartmentItem` --implements--> `View`  [EXTRACTED]
  ProfileHistory.swift →   _Bridges community 6 → community 4_
- `ProfileHistory` --implements--> `View`  [EXTRACTED]
  ProfileHistory.swift →   _Bridges community 6 → community 8_
- `ProfileIsLeaseHolderInAddress` --implements--> `View`  [EXTRACTED]
  ProfileIsTenantInAddress.swift →   _Bridges community 6 → community 0_
- `ProfilePublishPlaceItem` --implements--> `View`  [EXTRACTED]
  ProfilePublishPlace.swift →   _Bridges community 6 → community 5_

## Import Cycles
- None detected.

## Communities (10 total, 9 thin omitted)

### Community 0 - "ProfileIsLeaseHolderInAddress"
Cohesion: 0.33
Nodes (3): ProfileIsLeaseHolderInAddress, .body, .currentBinding

## Knowledge Gaps
- **9 isolated node(s):** `.body`, `.body`, `.id`, `.body`, `.currentBinding` (+4 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 18 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **9 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `ProfileIsLeaseHolderInAddress` connect `ProfileIsLeaseHolderInAddress` to `SwiftUI`, `View`?**
  _High betweenness centrality (0.262) - this node is a cross-community bridge._
- **What connects `.body`, `.body`, `.id` to the rest of the system?**
  _9 weakly-connected nodes found - possible missing edges._
- **Why does `UserCard` connect `UserCard` to `SwiftUI`, `View`?**
  _High betweenness centrality (0.204) - this node is a cross-community bridge._
- **Why does `ProfilePublishPlaceItem` connect `ProfilePublishPlaceItem` to `SwiftUI`, `View`?**
  _High betweenness centrality (0.174) - this node is a cross-community bridge._