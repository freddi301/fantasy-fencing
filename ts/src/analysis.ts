import { Map, Set } from "immutable";
import { contractedSimulationGraph, GameGraph, GameState, getGameStatus, isStarting, isTerminal } from "./game";
import { writeFileSync } from "fs";

// 2D action fighting game (real-time in visual presentation only)
// visually space and time appear nearly continuous
// the underlying simulation is fully discrete at a resolution of spaceStep meters and simulationTimeStep seconds per step
// the game is designed like a simplified chess with very limited time to decide
// the complete game graph is small enough so the game is completely solvable by brute force
// balance is validated under perfect play from both sides
// under mutual optimal play the game loops indefinitely — this is a draw by design
// victory emerges only when one player deviates from optimal strategy

// player state is the position of body and damage hitboxes, the current move, and the current move phase
// a player is dead when a damage hitbox overlaps its body hitbox (no healthbar)
// players have the same set of moves
// every move has frame data: a fixed duration in frames, prerequisites, and per-frame changes to game state like position and damage hitbox
// players can choose their next move when the previous one finishes
// this means that sometimes players decide simultaneously, sometimes only one player can decide, and sometimes neither can (when both are mid-move)
// when deciding simultaneously, neither player knows the other's choice until both have committed
// enumerating all combinations of moves from both players produces all possible sequences of game states
// game sequences start from a finite set of starting configurations
// game sequences end with the death of either or both players

// for analysis, we work with a simplified abstraction:
// we build a directed cyclic graph from those sequences from all possible sequences of game states
// nodes are points where either or both players can make a choice
// edges are the pair of choices made by both players at that node (one choice per player)
// where only one player decides, the other player's choice in the pair is their only available move

// moves are handcrafted
// all the graph statistics are used to check the balance of the game

// IMPORTANT!!!
// in the first part we defined states and moves for the game (that can be tought as a graph)
// but in the analisis graph node != state, edge != move

// Properties we want the game to have:
// every choice matters, should feel very consequential, minimal neutrale edges and nodes
// be within human limits of tactical reasoning under decisionTimeStep and Csikszentmihalyi
// follow all the state of the art metrics for this type of game
// skill ceiling without skill floor aka easy to learn, hard to master

// metrics for balancing the game

function consoleAssert(cond: boolean, msg: string) {
  if (!cond) {
    console.warn(msg);
  }
}

/** In meters — the resolution of the spatial simulation. */
const spaceStep = 0.5;
/** In seconds — the resolution of the temporal simulation. */
const simulationTimeStep = 0.25;
consoleAssert(simulationTimeStep >= 0.15, "human reaction hard limit");

/**
 * TODO calcualte, might be average or per node
 */
const decisionTimeStep = simulationTimeStep;

/**
 * The generated game graph
 */
const graph = contractedSimulationGraph;
type Node = GameState;
const nodes = graph.keySeq().toSet();

/** Is it a game starting state? */
const isStart = isStarting;
consoleAssert(nodes.filter(isStart).size! > 0, "there must be at least one start node");

/** Is it game ending state? */
const isSink = isTerminal;
consoleAssert(nodes.filter(isTerminal).size! > 0, "there must be at least one sink node");
graph.forEach((edges, source) => {
  if (isSink(source)) {
    consoleAssert(edges.size === 0, `sink node ${source} cannot have outgoing edges`);
  }
});

nodes.forEach((node) => {
  consoleAssert(!(isStart(node)! && isSink(node)!), `node ${node} cannot be both a start and a sink`);
});

/**
 * Total number of distinct points of decision.
 * TODO review this
 * Upper bound: humans can optimally recall ~400 distinct game situations per second of decision time.
 * At `timeStep=1.0s` (deliberate tactical reasoning) → ~400 states.
 */
const stateSpaceComplexity = nodes.size;
consoleAssert(stateSpaceComplexity > 27, "game too simple, simpler than tic-tac-toe");
const maxStateSpaceComplexity = Math.round(400 * decisionTimeStep);
consoleAssert(stateSpaceComplexity < maxStateSpaceComplexity, `game too complex to play optimally by humans under timeStep`);

/** Number of sinks in the graph. */
const sinkCount = nodes.filter(isSink).size!;
/** Number of non-terminal states — nodes with at least one outgoing edge. */
const nonTerminalNodeCount = stateSpaceComplexity - sinkCount;

/**
 * Total number of directed edges across the entire graph.
 *
 * Lower bound: sink nodes must average ≥ 2 edges,
 * ensuring meaningful branching and making cycles possible (required for draw-by-design).
 *
 * TODO refactor hicks part
 * Upper bound (Hick's Law): `RT = a + b·log₂(n)`, empirical constants `a=0.15s`, `b=0.15s`.
 * Solving for max options per player within `timeStep`: `n = 2^((timeStep − a) / b)`.
 * Clamped to minimum 2 (a node with 1 option is not a decision).
 * Combined edge count per node = `k_p1 × k_p2`, so max = `n²`.
 */
const globalEdgeCount = graph.reduce((sum, edges) => sum + edges.size, 0);
consoleAssert(globalEdgeCount >= 2 * nonTerminalNodeCount, "game too linear: non-terminal nodes average fewer than 2 choices");
/**
 * Maximum meaningful choices per player per turn, derived from Hick's Law.
 * @see {@link globalEdgeCount} for the full derivation.
 */
const hicksMaxOptionsPerPlayer = Math.max(2, Math.floor(2 ** ((decisionTimeStep - 0.15) / 0.15)));
consoleAssert(
  globalEdgeCount <= hicksMaxOptionsPerPlayer ** 2 * stateSpaceComplexity,
  `game too dense: average out-degree exceeds Hick's Law limit of ${hicksMaxOptionsPerPlayer}^2 per node`
);

/** TODO */
const globalBranchingFactorCombinedChoices = globalEdgeCount / nonTerminalNodeCount;
/** TODO player perceives only own choices?! maybe count precisely per node*/
const globalBranchingFactorPerPlayer = Math.sqrt(globalBranchingFactorCombinedChoices);

/**
 * Shortest number of edges from each node to the nearest start node
 */
let nodeStartDistance = graph.map(() => Infinity);
graph.forEach((_, source) => {
  if (isStart(source)) {
    nodeStartDistance = nodeStartDistance.set(source, 0);
    assignNodeStartDistance(source, 1);
  }
});
function assignNodeStartDistance(source: Node, distance: number) {
  graph.get(source)!.forEach((target) => {
    if (distance < nodeStartDistance.get(target)!) {
      nodeStartDistance = nodeStartDistance.set(target, distance);
      assignNodeStartDistance(target, distance + 1);
    }
  });
}

// ensure that all states can be played
nodeStartDistance.forEach((distance, node) => {
  consoleAssert(distance !== Infinity, `node ${node} is unreachable from starts`);
});

const averageStartDistance = nodeStartDistance.reduce((sum, d) => sum + d, 0) / stateSpaceComplexity;

let predecessors: Map<Node, Set<Node>> = graph.map(() => Set());
graph.forEach((edges, source) => {
  edges.forEach((target) => {
    predecessors = predecessors.set(target, predecessors.get(target)!.add(source));
  });
});

/**
 * Shortest number of edges from each node to the nearest sink
 */
let nodeSinkDistance = graph.map(() => Infinity);
predecessors.forEach((_, target) => {
  if (isSink(target)) {
    nodeSinkDistance = nodeSinkDistance.set(target, 0);
    assignNodeSinkDistance(target, 1);
  }
});
function assignNodeSinkDistance(target: Node, distance: number) {
  predecessors.get(target)!.forEach((source) => {
    if (distance < nodeSinkDistance.get(source)!) {
      nodeSinkDistance = nodeSinkDistance.set(source, distance);
      assignNodeSinkDistance(source, distance + 1);
    }
  });
}

// ensures game can always terminate
nodeSinkDistance.forEach((distance, node) => {
  consoleAssert(distance !== Infinity, `node ${node} is unreachable from sinks`);
});

const averageSinkDistance = nodeSinkDistance.reduce((sum, d) => sum + d, 0) / stateSpaceComplexity;

// check for expected game length
// Depth distribution (harmonium), nodeCount(depth) histogram, flat pacing, no arc
// Decision sharpness (regret), illusion of choice, all moves equivalent
// Advantage monotonicity, tension doesn't build toward resolution
// Girth, shortest cycle length, trivial stalling loops
// Merge ratio, avgInDegree / avgOutDegree by depth, state explosion, or over-convergence (hub problem)

// research Betweenness centrality, Closeness centrality, PageRank

// Edge betweenness is the number of shortest paths between all pairs of nodes that pass through a given edge
/*
**Edge betweenness** is the number of shortest paths between all pairs of nodes that pass through a given edge.

Formally for edge `(u, v)`:
```
betweenness(u,v) = Σ_{s≠t} [ shortest_paths_through(u,v)(s,t) / shortest_paths_total(s,t) ]
```

---

### Intuition

A high-betweenness edge is a **bottleneck** — remove it and many node pairs lose their shortest route to each other. It's a bridge in the flow of the graph.

---

### What it means in your game graph

**High betweenness edge** → a specific `(state, action)` pair that most game trajectories must pass through. In fencing terms: a **pivotal transition** — a move that nearly every game sequence goes through, regardless of how play unfolds before or after.

**Low betweenness edge** → a niche transition used only on one specific path. A specialist move.

---

### Why it's useful for game design

| Finding | Design implication |
|---|---|
| One or two edges with overwhelmingly high betweenness | Game has a "funnel" — most play converges to one exchange, reducing strategic variety |
| Betweenness evenly distributed | Many viable paths through the game — rich strategy |
| High betweenness on edges near the start | Opening choices dominate the whole game |
| High betweenness on edges near terminal nodes | Endgame is a bottleneck — one decisive exchange determines everything |

*/

// from every node, there must be at least one path to win, at least one to lose, at least one to draw

/*
Min 4 max 8 unique win sinks (per one player, not counting relative distance) adjust for 2 players, and lose conditions so

Reachability loss per move, how many nodes become unreachable after and edge. Narrowing future. Low is low collmmitment move. High is high commitment more.

Sink reachability delta per move. Less win option is sacrifice, less death options is defensive etc

Win loss ratio shift per move, gives risk/reward quality to moves

Move archetypes: by commitment, risk

Enforce very small neutral region of nodes for the game
*/

/*
## Reachability Delta: Nodes vs Sinks

These measure fundamentally different things:

| | Node reachability delta | Sink reachability delta |
|---|---|---|
| **Measures** | Strategic freedom | Tactical consequence |
| **High value means** | Move closes off many positions | Move changes win/loss landscape sharply |
| **Sensitive to** | Graph topology | Terminal structure |
| **Blind to** | Whether lost nodes matter | Whether lost nodes were neutral |

They can **diverge interestingly**:

- **High node delta, low sink delta** — you commit to a region of the graph but your win/loss options barely change. Positional move with low tactical consequence. Repositioning.
- **Low node delta, high sink delta** — you stay in similar territory but suddenly new kills are available or old ones close. Subtle but decisive. This is your **trap setup move**.
- **Both high** — aggressive committed attack, opens kills but burns your escape routes.
- **Both low** — pure neutral, safe cycling move.
*/

// properties for choices matter

// Decision Sharpness
// Value spread at each node — at a MAX node, compute max(children) - min(children). If this is near 0, all moves are equivalent and the choice doesn't matter. If it's near 1, one move wins and another loses. Average this across all nodes for a global score.
// Regret — how much do you lose by playing the second-best move instead of the best? High average regret = choices are sharp and consequential.

//Branching Relevance
// Effective branching factor — not just how many edges a node has, but how many have distinct values. A node with 5 edges all valued at 0.5 has effective branching of 1. You want high actual branching with value diversity.
// Trap density — proportion of nodes where at least one move leads to a strictly worse value class (e.g. from 0.5 to 0). These are the moments where mistakes are punished.

// Graph Structure
// Draw basin size — how many nodes are in the 0.5 region? Too large and the game feels endless and consequence-free. Too small and there's no tension, just a short forced win.
// Win/loss reachability — from any given 0.5 node, how many moves away is the nearest value-1 or value-0 node? Short distances = the game is always on a knife edge. Very long distances = the neutral zone feels inert.
// Bottleneck nodes — nodes that all winning paths pass through. If there are few of these, the game has clear dramatic turning points. Identifiable with max-flow / min-cut on the graph.

// Information Theoretic
// Policy entropy — a perfect player at a 0.5 node may have multiple equally-good 0.5 moves. High entropy here means the game has genuine strategic variety in draws. Low entropy means the optimal path is nearly forced and boring.
// Mistake sensitivity — perturb the optimal policy slightly (play a random move with probability ε) and measure how much the win probability drops. High sensitivity = the game punishes imprecision, choices really matter.

// avoid dominant regions

// research game temparature

// research non-degenerate game

// oucome entropy, how decided is the game from this node?

// avoid: I have 100 paths to victory but they all pass through one mandatory node

// calcualte advantege

// calculate entropy

// for each start node, research min and max distance to sink, average?

// for each sink node, research min and max distance to start, average?

// implement a check to ensure no strating node favors a specific plyer
// this rougly means that that players must be placed symmetrically in the arena in resting stance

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

//   the closer to victory the less options to win
//   this ensures that to win you have make enough right choices in a row, or the opponent must mistake a lot
//   since the game is for two players with same moveset this also means the close to defaut the more options to recover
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

function immutableJsToString(value: any) {
  return value.toString().replaceAll('"', "'");
}

function toGML(graph: GameGraph): string {
  const nodeIndex = Map([...graph.keys()].map((n, i) => [n, i]));

  const nodesGML = [...nodeIndex.entries()]
    .map(
      ([node, i]) => `  node [
    id ${i}
    label "${immutableJsToString(node)}"
    gameStatus "${getGameStatus(node)}"
    startDistance ${nodeStartDistance.get(node)}
    sinkDistance ${nodeSinkDistance.get(node)}
    playersWorldDistance ${Math.abs(node.characters.get("myself")!.position - node.characters.get("other")!.position)}
  ]`
    )
    .join("\n");

  const edgesGML = [...graph.entries()]
    .flatMap(([source, actions]) =>
      [...actions.entries()].map(
        ([action, target]) => `  edge [
    source ${nodeIndex.get(source)}
    target ${nodeIndex.get(target)}
    label "${immutableJsToString(action)}"
    myselfIntent "${action.get("myself")!.intent}"
    otherIntent "${action.get("other")!.intent}"
  ]`
      )
    )
    .join("\n");

  return `graph [
  directed 1
${nodesGML}
${edgesGML}
]`;
}

writeFileSync("game_graph.gml", toGML(contractedSimulationGraph));
