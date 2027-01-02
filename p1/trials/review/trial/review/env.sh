# The checkouts the cases run on. Set S to a directory holding worktrees of the two prototypes:
#   git worktree add $S/paths origin/base/p1-plan-paths && git worktree add $S/coll origin/base/p1-plan-collections
# coll-frozen is a copy of coll with frozen-libraries.patch, which adds the plan's freeze of PATHS_LIBRARIES.
S=${S:?set S}
export BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd) PATHS=$S/paths COLL=$S/coll
