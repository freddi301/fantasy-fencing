import { Map, Record, Stack } from "immutable";

type CharacterStatus = "still" | "movingLeft" | "movingRight";
const CharacterState = Record({
  status: "still" as CharacterStatus,
  position: 0,
});
type CharacterState = ReturnType<typeof CharacterState>;

const arenaSize = { min: 1, max: 8 };

const GameState = Record({
  characters: Map<string, CharacterState>(),
});
type GameState = ReturnType<typeof GameState>;

const initialGameState = GameState({
  characters: Map([
    ["myself", CharacterState({ status: "still", position: 3 })],
    ["other", CharacterState({ status: "still", position: 6 })],
  ]),
});

type CharacterAction = "moveLeft" | "moveRight" | undefined;

function getPossibleActions(state: CharacterState): Array<CharacterAction> {
  if (state.status === "still") {
    return [undefined, "moveLeft", "moveRight"];
  }
  return [undefined];
}

function clamp(x: number, min: number, max: number) {
  if (x < min) return min;
  if (x > max) return max;
  else return x;
}

function advance(
  gameState: GameState,
  actions: Map<string, CharacterAction>
): GameState {
  const characters = gameState.characters.map(
    (characterState, characterId): CharacterState => {
      const action = actions.get(characterId);
      switch (characterState.status) {
        case "still": {
          switch (action) {
            case undefined: {
              return characterState;
            }
            case "moveLeft": {
              return CharacterState({
                status: "movingLeft",
                position: clamp(
                  characterState.position - 1,
                  arenaSize.min,
                  arenaSize.max
                ),
              });
            }
            case "moveRight": {
              return CharacterState({
                status: "movingLeft",
                position: clamp(
                  characterState.position + 1,
                  arenaSize.min,
                  arenaSize.max
                ),
              });
            }
          }
        }
        case "movingLeft": {
          return CharacterState({
            status: "still",
            position: clamp(
              characterState.position - 1,
              arenaSize.min,
              arenaSize.max
            ),
          });
        }
        case "movingRight": {
          return CharacterState({
            status: "still",
            position: clamp(
              characterState.position + 1,
              arenaSize.min,
              arenaSize.max
            ),
          });
        }
      }
      throw new Error("impossible");
    }
  );
  return GameState({
    characters,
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
    graph = graph.set(oldState, graph.get(oldState, Map()));
    for (const myselfAction of getPossibleActions(
      oldState.characters.get("myself")!
    )) {
      for (const otherAction of getPossibleActions(
        oldState.characters.get("other")!
      )) {
        const actionsMap = Map([
          ["myself", myselfAction],
          ["other", otherAction],
        ]);
        const newState = advance(oldState, actionsMap);
        graph = graph.set(
          oldState,
          graph
            .get(oldState, Map<Actions, GameState>())
            .set(actionsMap, newState)
        );
        if (!graph.has(newState) && !toExploreStates.includes(newState)) {
          toExploreStates = toExploreStates.unshift(newState);
        }
      }
    }
  }
  console.log(graph.size);
}

makeGameGraph();
