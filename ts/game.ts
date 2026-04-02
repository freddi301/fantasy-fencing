import { Map, Record, Stack } from "immutable";
import { writeFileSync } from "fs";

const CharacterBaseState = {
  position: 0,
};

type Direction = -1 | 1;

const CharacterStateStill = Record({
  ...CharacterBaseState,
  status: "still" as const,
});
const CharacterStateMoving = Record({
  ...CharacterBaseState,
  status: "moving" as const,
  direction: 1 as Direction,
});

type CharacterState =
  | ReturnType<typeof CharacterStateStill>
  | ReturnType<typeof CharacterStateMoving>;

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

type CharacterAction =
  | ReturnType<typeof CharacterActionNothing>
  | ReturnType<typeof CharacterActionMove>;

function getPossibleActions(state: CharacterState): Array<CharacterAction> {
  const actions: Array<CharacterAction> = [];
  actions.push(CharacterActionNothing());
  if (state.status === "still") {
    actions.push(CharacterActionMove({ direction: 1 }));
    actions.push(CharacterActionMove({ direction: -1 }));
  }
  return actions;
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
      const action = actions.get(characterId)!;
      switch (characterState.status) {
        case "moving": {
          switch (action.intent) {
            case "nothing": {
              return CharacterStateStill({
                position: clamp(
                  characterState.position + characterState.direction,
                  arenaSize.min,
                  arenaSize.max
                ),
              });
            }
            default:
              throw new Error("impossible");
          }
        }
        case "still": {
          switch (action.intent) {
            case "nothing": {
              return characterState;
            }
            case "move": {
              if (
                characterState.position + action.direction < arenaSize.min ||
                characterState.position + action.direction > arenaSize.max
              ) {
                return CharacterStateStill({
                  position: characterState.position,
                });
              }
              return CharacterStateMoving({
                direction: action.direction,
                position: clamp(
                  characterState.position + action.direction,
                  arenaSize.min,
                  arenaSize.max
                ),
              });
            }
            default:
              throw new Error("impossible");
          }
        }
        default:
          throw new Error("impossible");
      }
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
  return graph;
}

function immutableJsToString(value: any) {
  return value.toString().replaceAll('"', "'");
}

function toGEXF(graph: Map<GameState, Map<Actions, GameState>>): string {
  const nodes = new Set<string>();
  const edges: { source: string; target: string; label: string }[] = [];

  for (const [source, actions] of graph) {
    nodes.add(immutableJsToString(source));
    for (const [action, target] of actions) {
      nodes.add(immutableJsToString(target));
      edges.push({
        source: immutableJsToString(source),
        target: immutableJsToString(target),
        label: immutableJsToString(action),
      });
    }
  }

  const nodeXml = [...nodes]
    .map((id) => `      <node id="${id}" label="${id}" />`)
    .join("\n");

  const edgeXml = edges
    .map(
      (e, i) =>
        `      <edge id="${i}" source="${e.source}" target="${e.target}" label="${e.label}" />`
    )
    .join("\n");

  return `<?xml version="1.0" encoding="UTF-8"?>
<gexf xmlns="http://gexf.net/1.3" version="1.3">
  <graph defaultedgetype="directed">
    <nodes>
${nodeXml}
    </nodes>
    <edges>
${edgeXml}
    </edges>
  </graph>
</gexf>`;
}

writeFileSync("game_graph.gexf", toGEXF(makeGameGraph()));
