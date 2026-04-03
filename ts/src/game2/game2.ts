// this is a typescript file, all comments will eventually be converted to code

// 2D action fighting game (real-time in visual presentation only)
// visually space and time appear nearly continuous
// the underlying simulation is fully discrete at a resolution of spaceStep meters and timeStep seconds per step
// the game is designed like a simplified chess with very limited time to decide:
// the complete game graph is small enough so the game is completely solvable by brute force,
// balance is validated under perfect play from both sides
// under mutual optimal play the game loops indefinitely — this is a draw by design
// victory emerges only when one player deviates from optimal strategy

// player state is the position of body and damage hitboxes, the current move, and the current frame
// a player is dead when a damage hitbox overlaps its body hitbox (no healthbar)
// players have the same set of moves
// every move has frame data: a fixed duration in frames, prerequisites, and per-frame changes to game state like position and damage hitbox
// players can choose their next move when the previous one finishes
// this means that sometimes players decide simultaneously, sometimes only one player can decide, and sometimes neither can (when both are mid-move)
// when deciding simultaneously, neither player knows the other's choice until both have committed
// enumerating all combinations of moves from both players produces all possible sequences of game states
// sequences start from a finite set of starting configurations.
// they end with the death of either or both players

// for analysis, we work with a simplified abstraction:
// we first enumerate all sequences by combining all moves from both players, then build a directed cyclic graph from those sequences
// nodes are points where either or both players can make a choice
// edges are the pair of choices made by both players at that node (one choice per player)
// where only one player decides, the other player's choice in the pair is their only available move

// moves are handcrafted
// all the graph statistics are used to check the balance of the game

// metrics for balancing the game

/** In meters — the resolution of the spatial simulation. */
const spaceStep = 0.5;
/** In seconds — the resolution of the temporal simulation. */
const timeStep = 0.25;
console.assert(timeStep >= 0.15, "human reaction hard limit");

/**
 * The generated game graph.
 *
 * - First-level index is the state id.
 * - `graph[stateId][edgeIndex]` is the target state id of that edge.
 */
const graph: Array<Array<number>> = [];

/** `true` only for state 0, the unique starting state. */
const isInitialState = [true, ...new Array(graph.length - 1).fill(false)];
/** `isTerminalState[stateId]` is `true` when the state has no outgoing edges (sink). */
const isTerminalState = graph.map((edges) => edges.length === 0);

/**
 * Total number of distinct game states.
 *
 * Upper bound: humans can optimally recall ~400 distinct game situations per second of decision time.
 * At `timeStep=1.0s` (deliberate tactical reasoning) → ~400 states.
 */
const stateSpaceComplexity = graph.length;
console.assert(stateSpaceComplexity > 27, "game too simple, simpler than tic-tac-toe");
const maxStateSpaceComplexity = Math.round(400 * timeStep);
console.assert(stateSpaceComplexity < maxStateSpaceComplexity, `game too complex to play optimally by humans under timeStep`);

/** Number of terminal states (sinks) in the graph. */
const terminalStateCount = isTerminalState.filter(Boolean).length;
/** Number of non-terminal states — nodes with at least one outgoing edge. */
const nonTerminalStateCount = stateSpaceComplexity - terminalStateCount;

/**
 * Total number of directed edges across the entire graph.
 *
 * Lower bound: non-terminal nodes must average ≥ 2 edges,
 * ensuring meaningful branching and making cycles possible (required for draw-by-design).
 *
 * Upper bound (Hick's Law): `RT = a + b·log₂(n)`, empirical constants `a=0.15s`, `b=0.15s`.
 * Solving for max options per player within `timeStep`: `n = 2^((timeStep − a) / b)`.
 * Clamped to minimum 2 (a node with 1 option is not a decision).
 * Combined edge count per node = `k_p1 × k_p2`, so max = `n²`.
 */
const globalEdgeCount = graph.reduce((sum, edges) => sum + edges.length, 0);
console.assert(globalEdgeCount >= 2 * nonTerminalStateCount, "game too linear: non-terminal nodes average fewer than 2 choices");
/**
 * Maximum meaningful choices per player per turn, derived from Hick's Law.
 * @see {@link globalEdgeCount} for the full derivation.
 */
const hicksMaxOptionsPerPlayer = Math.max(2, Math.floor(2 ** ((timeStep - 0.15) / 0.15)));
console.assert(
  globalEdgeCount <= hicksMaxOptionsPerPlayer ** 2 * stateSpaceComplexity,
  `game too dense: average out-degree exceeds Hick's Law limit of ${hicksMaxOptionsPerPlayer}^2 per node at timeStep=${timeStep}s`
);

/**
 * Transpose of {@link graph}: `inverseGraph[targetId]` lists all source state ids
 * with an edge into `targetId`.
 */
const inverseGraph: Array<Array<number>> = graph.map(() => []);
graph.forEach((edges, sourceId) => {
  edges.forEach((targetId) => {
    inverseGraph[targetId]!.push(sourceId);
  });
});

/**
 * Sink distance: shortest number of edges from each node to the nearest terminal state.
 * Computed via BFS seeded from all terminal nodes over {@link inverseGraph}.
 * Nodes unreachable from any terminal state retain `Infinity`.
 */
const nodeShortestDistanceFromTerminal = graph.map(() => Infinity);
inverseGraph.forEach((_, targetId) => {
  if (isTerminalState[targetId]!) {
    nodeShortestDistanceFromTerminal[targetId] = 0;
    assignNodeShortestDistanceFromTerminal(targetId, 1);
  }
});
/**
 * Recursively propagates sink-distance values backwards through {@link inverseGraph}.
 *
 * @param targetId - The node whose predecessors should be updated.
 * @param depth - The sink distance to assign to each predecessor.
 */
function assignNodeShortestDistanceFromTerminal(targetId: number, distance: number) {
  inverseGraph[targetId]!.forEach((sourceId) => {
    if (distance < nodeShortestDistanceFromTerminal[sourceId]!) {
      nodeShortestDistanceFromTerminal[sourceId] = distance;
    }
    assignNodeShortestDistanceFromTerminal(sourceId, distance + 1);
  });
}

nodeShortestDistanceFromTerminal.forEach((distance, nodeId) => {
  console.assert(distance !== Infinity, `node ${nodeId} is unreachable from terminal nodes`);
});

// graph average depth
// minimum number of decision to win/lose, without revisiting
//   min too short make game trivial
//   max too long make game too complex
//   average min max, reasearch if useful and actual formula
//   low the game is tactical
//   high the game is strategic
//   we want the game to be tactical (since modeling fighting game), research good numbers for this

// node_count(depth)
//   controls the pacing/harmonium
//   should be low at zero_depth, high at mid_depth, low at max_depth

// effective_branching_factor
//   geometric mean of out_degree across all depth levels
//   more stable than average out_degree since it smooths spikes at specific depths
//   min research good formula
//   max research good formula
//   low game feels linear
//   high game feels overwhelming

// monotone_reachability_gradient
//   the closer to victory the less options to win
//   this ensures that to win you have make right choices consitently enough, or the opponent must mistake a lot
//   research meaning and formula

// harmonium (aka node count distribution by depth)
//   this comes from game design
//   early game: few options, low merge, establish direction, learning the game
//   mid game: more options, mid merge, more strategy, exploration
//   late game: few options, high merge, high tension, hight stakes, resolition
//   research formula, maybe bell curve

// out_degree(node)
//    number of choices at a node
//    min research good formula
//    max research good formula
//    avg min max research if useful
//    low makes game trivial
//    high makes game too complex

// out_degree(node, depth)
//    this helps enforce harmonium, research good formula
//    min research good formula
//    max research good formula
//    avg min max research if useful

// in_degree(node)
//   number of choices that lead to a node
//   min research good formula
//   max research good formula, investigate max_in_degree(node) ≤ ceil(avg_in_degree * 1.5)
//   avg min max research if useful
//   low too many unique paths, hard to learn for the player
//   high creates too many hubs

// in_degree(node, depth)
//   research if useful

// hubs
//   states that are very easy to reach
//   makes choices unintersting
//   players tend to be too often in those states
//   research formula to manage how many hubs and sensible in_degree out_degree

// overlap
//   shared successors between choices, how similar choices are in outcome
//   min research good formula
//   max research good formula
//   avg min max research if useful
//   low makes choices meaningful
//   high makes choices feel like illusion of choice

// choice_symmetry
//   reserach what it means

// local_branching_entropy (aka Shannon entropy)
//   unpredicability of a decision
//   high uncertainty, bluffing
//   low almost deterministic play

// average_out_degree (aka globalEdgeCount / stateSpaceComplexity)
//   average number of edges per node
//   min research good formula
//   max research good formula
//   high complex, chaotic
//   low simple, predictable

// if out_degree(d) ↑  ⇒ merge_ratio(d) must also ↑ to prevent state explosion

// merge_ratio (aka in/out-degree convergence ratio)
//   how much paths collapse into one
//   min research good formula
//   max research good formula
//   avg min max research if useful
//   low too many unique paths, hard to learn for the player
//   high creates too many hubs, makes choices feel like illusion of choice

// merge_ration(depth)
//   influences pacing
//   should increase with depth

// path_count
//   unique paths from start to terminal nodes
//   measures total strategic space
//   min research good formula
//   max research good formula
//   avg min max research if useful
//   low game is trivial
//   high game too complex

// path_count(depth)
//   measures total strategic space
//   min research good formula
//   max research good formula
//   avg min max research if useful

// path_diversity (aka Jaccard dissimilarity between paths)
//   similarity between paths in terms of nodes they share
//   min research good formula
//   max research good formula
//   avg min max research if useful
//   low many paths are similar, illusion of choice
//   high many paths are unique, meaningful choice
//   we want it average-high, to make choices matter but not decision tree

// centrality(node) (aka betweenness centrality)
//   fraction of all shortest paths passing through a node
//   detects highway/hub node
//   min research good formula
//   max research good formula
//   avg min max research if useful
//   high its a hub
//   low forced play

// centrality(node, depth)
//   research if useful

// strongly_connected_components
//   detects loops, stalling
//   min research good formula
//   max research good formula
//   avg min max research if useful

// girth
//   length of the shortest cycle in the graph
//   directly measures the minimum stalling loop length
//   too short: players can stall trivially
//   too long: loops are irrelevant in practice

// betweenness_centrality(node) — see centrality(node)

// diameter
//   shortest path between any two nodes
//   research if useful
//   min research good formula
//   max research good formula
//   avg min max research if useful

// global_density (aka graph density)
//   globalEdgeCount / (stateSpaceComplexity * (stateSpaceComplexity - 1))
//   fraction of all possible directed edges that actually exist, a value between 0 and 1
//   research

// interaction_density
//   research

// temperature (from Go)
//   value of the best available move at a node — how much the game state can change from this point
//   high: the node is volatile, one good move can swing the game
//   low: the node is settled, moves have little impact
//   relates to monotone_reachability_gradient: temperature should decrease as depth increases

// at each node and depth there must be
//  at least one edge to higher depth
//  at least one edge to lower depth
//  this ensures that the game can be completed, and that the player can recover from mistakes
