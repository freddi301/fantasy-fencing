import { Map, Record, Stack } from "immutable";
import { writeFileSync } from "fs";

const CharacterBaseState = {
  position: 0,
};

type Direction = -1 | 1;

const CharacterStateDead = Record({
  ...CharacterBaseState,
  status: "dead" as const,
});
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
});

type CharacterState =
  | ReturnType<typeof CharacterStateDead>
  | ReturnType<typeof CharacterStateStill>
  | ReturnType<typeof CharacterStateMoving>
  | ReturnType<typeof CharacterStateAttacking>;

const arenaSize = { min: 1, max: 5 };

const GameState = Record({
  characters: Map<string, CharacterState>(),
});
type GameState = ReturnType<typeof GameState>;

const initialGameState = GameState({
  characters: Map([
    ["myself", CharacterStateStill({ position: 2 })],
    ["other", CharacterStateStill({ position: 4 })],
  ]),
});

const CharacterActionNothing = Record({
  intent: "nothing" as const,
});
const CharacterActionMove = Record({
  intent: "move" as const,
  direction: 1 as Direction,
});
const CharacterActionAttack = Record({
  intent: "attack" as const,
  direction: 1 as Direction,
});

type CharacterAction =
  | ReturnType<typeof CharacterActionNothing>
  | ReturnType<typeof CharacterActionMove>
  | ReturnType<typeof CharacterActionAttack>;

function getPossibleActions(state: CharacterState): Array<CharacterAction> {
  const actions: Array<CharacterAction> = [];
  actions.push(CharacterActionNothing());
  if (state.status === "still") {
    actions.push(CharacterActionMove({ direction: 1 }));
    actions.push(CharacterActionMove({ direction: -1 }));
    actions.push(CharacterActionAttack({ direction: 1 }));
    actions.push(CharacterActionAttack({ direction: -1 }));
  }
  return actions;
}

function clamp(x: number, min: number, max: number) {
  if (x < min) return min;
  if (x > max) return max;
  else return x;
}

function advance(gameState: GameState, actions: Map<string, CharacterAction>): GameState {
  const characters = gameState.characters
    .map((characterState, characterId, characters) => {
      if (isHit(characterId, GameState({ characters }))) {
        return CharacterStateDead({
          position: characterState.position,
        });
      }
      return characterState;
    })
    .map((characterState, characterId): CharacterState => {
      const action = actions.get(characterId)!;
      switch (characterState.status) {
        case "dead": {
          return characterState;
        }
        case "still": {
          switch (action.intent) {
            case "nothing": {
              return characterState;
            }
            case "move": {
              return CharacterStateMoving({
                direction: action.direction,
                position: clamp(characterState.position + action.direction, arenaSize.min, arenaSize.max),
              });
            }
            case "attack": {
              return CharacterStateAttacking({
                direction: action.direction,
                position: clamp(characterState.position + action.direction, arenaSize.min, arenaSize.max),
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
                position: clamp(characterState.position + characterState.direction, arenaSize.min, arenaSize.max),
              });
            }
            default:
              throw new Error("impossible");
          }
        }
        case "attacking": {
          switch (action.intent) {
            case "nothing": {
              return CharacterStateStill({
                position: clamp(characterState.position, arenaSize.min, arenaSize.max),
              });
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

function isHit(characterId: string, gameState: GameState) {
  const myself = gameState.characters.get(characterId)!;
  return gameState.characters.some((other) => {
    if (other.status == "attacking") {
      if (myself.position === other.position + other.direction) {
        return true;
      }
    }
    return false;
  });
}

type Actions = Map<string, CharacterAction>;
type GameGraph = Map<GameState, Map<Actions, GameState>>;

function makeGameGraph() {
  let graph: GameGraph = Map();
  let toExploreStates = Stack([initialGameState]);
  while (toExploreStates.size) {
    const oldState = toExploreStates.first()!;
    toExploreStates = toExploreStates.shift();
    const gameStatus = getGameStatus(oldState);
    graph = graph.set(oldState, graph.get(oldState, Map<Actions, GameState>()));
    if (gameStatus === "ongoing") {
      const myselfPossibleActions = getPossibleActions(oldState.characters.get("myself")!);
      const otherPossibleActions = getPossibleActions(oldState.characters.get("other")!);
      for (const myselfAction of myselfPossibleActions) {
        for (const otherAction of otherPossibleActions) {
          const actionsMap = Map([
            ["myself", myselfAction],
            ["other", otherAction],
          ]);
          const newState = advance(oldState, actionsMap);
          graph = graph.set(oldState, graph.get(oldState)!.set(actionsMap, newState));
          if (!graph.has(newState) && !toExploreStates.includes(newState)) {
            toExploreStates = toExploreStates.unshift(newState);
          }
        }
      }
    }
  }
  return graph;
}

function isDead(characterId: string, gameState: GameState) {
  const character = gameState.characters.get(characterId)!;
  return character.status === "dead";
}

function getGameStatus(gameState: GameState) {
  if (isDead("myself", gameState) && isDead("other", gameState)) {
    return "draw";
  } else if (isDead("myself", gameState)) {
    return "lost";
  } else if (isDead("other", gameState)) {
    return "won";
  } else {
    return "ongoing";
  }
}

// const u = isHit(
//   "myself",
//   GameState({
//     characters: Map<string, CharacterState>([
//       ["myself", CharacterStateStill({ position: 2 })],
//       ["other", CharacterStateAttacking({ position: 3, direction: -1 })],
//     ]),
//   })
// );
// console.log(u);

function immutableJsToString(value: any) {
  return value.toString().replaceAll('"', "'");
}

function toGML(graph: Map<GameState, Map<Actions, GameState>>): string {
  const nodeIndex = Map([...graph.keys()].map((n, i) => [n, i]));

  const nodesGML = [...nodeIndex.entries()]
    .map(
      ([node, i]) => `  node [
    id ${i}
    label "${immutableJsToString(node)}"
    gameStatus "${getGameStatus(node)}"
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

writeFileSync("game_graph.gml", toGML(makeGameGraph()));
