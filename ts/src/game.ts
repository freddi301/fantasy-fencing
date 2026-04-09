import { Map, Record, Stack, Set } from "immutable";

const CharacterBaseState = {
  position: 0,
};

type Direction = -1 | 1;

type CharacterId = "myself" | "other";

const CharacterStateStill = Record({
  ...CharacterBaseState,
  status: "still" as const,
});
const CharacterStateMoving = Record({
  ...CharacterBaseState,
  status: "moving" as const,
  direction: 1 as Direction,
});
const CharacterStateAttacking = Record({
  ...CharacterBaseState,
  status: "attacking" as const,
  direction: 1 as Direction,
  phase: 1 as 1 | 2,
});
const CharacterStateJudging = Record({
  ...CharacterBaseState,
  status: "judging" as const,
  direction: 1 as Direction,
  phase: 1 as 1 | 2 | 3,
});

type CharacterState =
  | ReturnType<typeof CharacterStateStill>
  | ReturnType<typeof CharacterStateMoving>
  | ReturnType<typeof CharacterStateAttacking>
  | ReturnType<typeof CharacterStateJudging>;

const arenaSize = 3;

const GameState = Record({
  characters: Map<CharacterId, CharacterState>(),
});
export type GameState = ReturnType<typeof GameState>;

const initialGameStates = Set([
  GameState({
    characters: Map([
      ["myself", CharacterStateStill({ position: -1 })],
      ["other", CharacterStateStill({ position: 1 })],
    ]),
  }),
]);

const CharacterActionNothing = Record({
  intent: "nothing" as const,
});
const CharacterActionWait = Record({
  intent: "wait" as const,
});
const CharacterActionMove = Record({
  intent: "move" as const,
  direction: 1 as Direction,
});
const CharacterActionAttack = Record({
  intent: "attack" as const,
  direction: 1 as Direction,
});
const CharacterActionJudge = Record({
  intent: "judge" as const,
  direction: 1 as Direction,
});

type CharacterAction =
  | ReturnType<typeof CharacterActionNothing>
  | ReturnType<typeof CharacterActionWait>
  | ReturnType<typeof CharacterActionMove>
  | ReturnType<typeof CharacterActionAttack>
  | ReturnType<typeof CharacterActionJudge>;

function getPossibleActions(state: CharacterState): Array<CharacterAction> {
  const actions: Array<CharacterAction> = [];
  if (state.status === "still") {
    actions.push(CharacterActionWait());
    actions.push(CharacterActionMove({ direction: 1 }));
    actions.push(CharacterActionMove({ direction: -1 }));
    actions.push(CharacterActionAttack({ direction: 1 }));
    actions.push(CharacterActionAttack({ direction: -1 }));
    actions.push(CharacterActionJudge({ direction: 1 }));
    actions.push(CharacterActionJudge({ direction: -1 }));
  } else {
    actions.push(CharacterActionNothing());
  }
  return actions;
}

function clamp(x: number, min: number, max: number) {
  if (x < min) return min;
  if (x > max) return max;
  else return x;
}

function advance(gameState: GameState, actions: Map<string, CharacterAction>): GameState {
  for (const [characterId] of gameState.characters) {
    if (isHit(characterId, GameState(gameState))) {
      throw new Error("cannot simulate past death");
    }
  }
  const characters = gameState.characters.map((characterState, characterId): CharacterState => {
    const action = actions.get(characterId)!;
    switch (characterState.status) {
      case "still": {
        switch (action.intent) {
          case "wait": {
            return characterState;
          }
          case "move": {
            return CharacterStateMoving({
              direction: action.direction,
              position: clamp(characterState.position + action.direction, -arenaSize, arenaSize),
            });
          }
          case "attack": {
            return CharacterStateAttacking({
              direction: action.direction,
              phase: 1,
              position: clamp(characterState.position + action.direction, -arenaSize, arenaSize),
            });
          }
          case "judge": {
            return CharacterStateJudging({
              direction: action.direction,
              phase: 1,
              position: clamp(characterState.position + action.direction, -arenaSize, arenaSize),
            });
          }
          default:
            throw new Error("impossible");
        }
      }
      case "moving": {
        switch (action.intent) {
          case "nothing": {
            return CharacterStateStill({
              position: clamp(characterState.position + characterState.direction, -arenaSize, arenaSize),
            });
          }
          default:
            throw new Error("impossible");
        }
      }
      case "attacking": {
        switch (action.intent) {
          case "nothing": {
            switch (characterState.phase) {
              case 1:
                return CharacterStateAttacking({
                  phase: 2,
                  direction: characterState.direction,
                  position: clamp(characterState.position, -arenaSize, arenaSize),
                });
              case 2:
                return CharacterStateStill({
                  position: clamp(characterState.position, -arenaSize, arenaSize),
                });
              default:
                throw new Error("impossible");
            }
          }
          default:
            throw new Error("impossible");
        }
      }
      case "judging": {
        switch (action.intent) {
          case "nothing": {
            switch (characterState.phase) {
              case 1:
                return CharacterStateJudging({
                  phase: 2,
                  direction: characterState.direction,
                  position: clamp(characterState.position + characterState.direction, -arenaSize, arenaSize),
                });
              case 2:
                return CharacterStateJudging({
                  phase: 3,
                  direction: characterState.direction,
                  position: clamp(characterState.position + characterState.direction, -arenaSize, arenaSize),
                });
              case 3:
                return CharacterStateStill({
                  position: clamp(characterState.position, -arenaSize, arenaSize),
                });
              default:
                throw new Error("impossible");
            }
          }
          default:
            throw new Error("impossible");
        }
      }
      default:
        throw new Error("impossible");
    }
  });
  return GameState({
    characters,
  });
}

function isHit(characterId: CharacterId, gameState: GameState) {
  const myself = gameState.characters.get(characterId)!;
  return gameState.characters.some((other) => {
    if (other.status == "attacking" && other.phase === 1) {
      if (myself.position === other.position + 1 * other.direction) {
        return true;
      }
    }
    if (other.status == "judging" && (other.phase === 2 || other.phase === 3)) {
      if (myself.position === other.position + 1 * other.direction || myself.position === other.position + 2 * other.direction) {
        return true;
      }
    }
    return false;
  });
}

export function getGameStatus(gameState: GameState) {
  if (isHit("myself", gameState) && isHit("other", gameState)) {
    return "draw";
  } else if (isHit("myself", gameState)) {
    return "lost";
  } else if (isHit("other", gameState)) {
    return "won";
  } else {
    return "ongoing";
  }
}

export function isStarting(gameState: GameState) {
  return initialGameStates.has(gameState);
}

export function isTerminal(gameState: GameState) {
  return getGameStatus(gameState) !== "ongoing";
}

type Actions = Map<CharacterId, CharacterAction>;
export type GameGraph = Map<GameState, Map<Actions, GameState>>;

function safeAddNode(graph: GameGraph, source: GameState): GameGraph {
  return graph.set(source, graph.get(source, Map<Actions, GameState>()));
}

function safeAddEdge(graph: GameGraph, source: GameState, action: Actions, target: GameState): GameGraph {
  const existingTarget = graph.get(source)?.get(action);
  if (existingTarget !== undefined && !existingTarget.equals(target)) {
    throw new Error("inconsitent edge insertion");
  }
  return graph.set(source, graph.get(source, Map<Actions, GameState>()).set(action, target));
}

function makeGraph() {
  let graph: GameGraph = Map();
  let toExploreStates = Stack(initialGameStates);
  while (toExploreStates.size) {
    const oldState = toExploreStates.first()!;
    toExploreStates = toExploreStates.shift();
    graph = safeAddNode(graph, oldState);
    if (!isTerminal(oldState)) {
      const myselfPossibleActions = getPossibleActions(oldState.characters.get("myself")!);
      const otherPossibleActions = getPossibleActions(oldState.characters.get("other")!);
      if (!myselfPossibleActions.length) throw new Error("at least a noop is needed");
      if (!otherPossibleActions.length) throw new Error("at least a noop is needed");
      for (const myselfAction of myselfPossibleActions) {
        for (const otherAction of otherPossibleActions) {
          const actions = Map([
            ["myself", myselfAction],
            ["other", otherAction],
          ]) as Actions;
          const newState = advance(oldState, actions);
          graph = safeAddEdge(graph, oldState, actions, newState);
          if (!graph.has(newState) && !toExploreStates.includes(newState)) {
            toExploreStates = toExploreStates.unshift(newState);
          }
        }
      }
    }
  }
  return graph;
}

const simulationGraph = makeGraph();

// -----

/**
 * A contracted version of the simulation graph with no-choice nodes removed.
 *
 * A no-choice node is one where the only available action pair is
 * `{myself: nothing, other: nothing}` — both characters are mid-action
 * so neither player has a real decision to make.
 *
 * Contraction: for every edge `A --action--> B` where B leads into a
 * deterministic no-choice chain `B -> C -> ... -> Z`, replace it with a
 * direct edge `A --action--> Z`, where Z is the first node with real choices
 * (or a terminal sink). No-choice nodes are dropped entirely.
 */
const nothingAction: Actions = Map([
  ["myself", CharacterActionNothing()],
  ["other", CharacterActionNothing()],
]);

function isNoChoiceNode(graph: GameGraph, state: GameState): boolean {
  const actions = graph.get(state)!;
  if (isTerminal(state)) return false; // terminal nodes are not no-choice nodes
  return actions.size === 1 && actions.has(nothingAction);
}

/** Follow the deterministic no-choice chain until reaching a real-choice node or a sink. */
function resolveNoChoiceChain(graph: GameGraph, state: GameState): GameState {
  let current = state;
  while (isNoChoiceNode(graph, current)) {
    current = graph.get(current)!.get(nothingAction)!;
  }
  return current;
}

/**
 * TODO
 * we need to track when last decision occurred
 * since we are removing no-choice nodes
 * at every node players had different amount of time to think
 */
function contractGraphByChoice(graph: GameGraph): GameGraph {
  let contracted: GameGraph = Map();
  for (const [state, actionsToTargets] of graph) {
    if (!isNoChoiceNode(graph, state)) {
      // drop intermediate no-choice nodes
      const contractedActions = actionsToTargets.map((target) => resolveNoChoiceChain(graph, target));
      contracted = contracted.set(state, contractedActions);
    }
  }
  return contracted;
}

function flipCharacterState(state: CharacterState): CharacterState {
  switch (state.status) {
    case "moving":
      return CharacterStateMoving({ position: -state.position, direction: -state.direction as Direction });
    case "attacking":
      return CharacterStateAttacking({ position: -state.position, phase: state.phase, direction: -state.direction as Direction });
    case "judging":
      return CharacterStateJudging({ position: -state.position, phase: state.phase, direction: -state.direction as Direction });
    default:
      return state.set("position", -state.position);
  }
}

function flipGameState(state: GameState): GameState {
  return GameState({
    characters: state.characters.map(flipCharacterState),
  });
}

function flipCharacterAction(action: CharacterAction): CharacterAction {
  switch (action.intent) {
    case "move":
      return CharacterActionMove({ direction: -action.direction as Direction });
    case "attack":
      return CharacterActionAttack({ direction: -action.direction as Direction });
    case "judge":
      return CharacterActionJudge({ direction: -action.direction as Direction });
    default:
      return action;
  }
}

function flipActions(actions: Actions): Actions {
  return actions.map(flipCharacterAction);
}

function characterFacingDirection(state: CharacterState): number {
  return state.status === "moving" || state.status === "attacking" || state.status === "judging" ? state.direction : 0;
}

/**
 * Lexicographic canonical ordering: pick the representative where
 * "myself" is on the left. Compares state vs its mirror on the first
 * field that differs under flipping (positions, then directions).
 */
function needsFlipping(state: GameState): boolean {
  const myself = state.characters.get("myself")!;
  const other = state.characters.get("other")!;

  const myselfIsOnTheRight = myself.position > 0;
  const myselfIsOnTheLeft = myself.position < 0;
  if (myselfIsOnTheRight) return true;
  if (myselfIsOnTheLeft) return false;

  // myself is at center — break tie by other's position
  const otherIsOnTheRight = other.position > 0;
  const otherIsOnTheLeft = other.position < 0;
  if (otherIsOnTheRight) return true;
  if (otherIsOnTheLeft) return false;

  // both at center — break tie by facing direction
  const myselfFacingRight = characterFacingDirection(myself) > 0;
  const myselfFacingLeft = characterFacingDirection(myself) < 0;
  if (myselfFacingRight) return true;
  if (myselfFacingLeft) return false;

  const otherFacingRight = characterFacingDirection(other) > 0;

  return otherFacingRight;
}

/**
 * always flip the game so that "myself" is on the left side of the arena
 */
function contractGraphByPositioning(graph: GameGraph): GameGraph {
  let contracted: GameGraph = Map();
  for (const [source, actionsToState] of graph) {
    contracted = safeAddNode(contracted, needsFlipping(source) ? flipGameState(source) : source);
    for (const [action, target] of actionsToState) {
      contracted = safeAddEdge(
        contracted,
        needsFlipping(source) ? flipGameState(source) : source,
        needsFlipping(source) ? flipActions(action) : action,
        needsFlipping(target) ? flipGameState(target) : target
      );
    }
  }
  return contracted;
}

if (
  !contractGraphByChoice(contractGraphByPositioning(simulationGraph)).equals(
    contractGraphByPositioning(contractGraphByChoice(simulationGraph))
  )
) {
  throw new Error("contractGraphByChoice and contractGraphByPositioning should commute");
}

export const contractedSimulationGraph = contractGraphByChoice(contractGraphByPositioning(simulationGraph));
