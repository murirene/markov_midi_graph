import Graph from "./datastructure/Graph"
import { type Node } from "./datastructure/Node"

export type Node = {
  nodeId: number
  value: string | null
  x: number
  y: number
}

export type MidiState = {
  midiGraph: Graph<string>
}

export type MidiAction =
  | { type: "add node"; node: Node }
  | { type: "load graph"; graph: Graph<string> }

export default function graphReducer(
  state: MidiState,
  action: MidiAction,
): MidiState {
  switch (action.type) {
    case "add node": {
      const newGraph = state.midiGraph.clone()
      return {
        midiGraph: newGraph.addNode(action.node.nodeId, action.node.value, {
          x: action.node.x,
          y: action.node.y,
        }),
      }
    }
    case "delete node": {
      const newGraph = state.midiGraph.clone().removeNode(action.nodeId)
      return { midiGraph: newGraph }
    }
    case "load graph": {
      return { midiGraph: action.graph }
    }

    default:
      throw Error("Unknown state")
  }
}
