import { type MidiAction } from "./graphReducer.ts"
import { type Coordinate } from "./datastructure/Node.ts"
import Graph from "./datastructure/Graph.ts"

type CreateNodeReq = {
  coordinate: Coordinate
}

// todo finish this out
export const createNode = (req: CreateNodeReq): Promise<MidiAction> =>
  fetch("/api/nodes/", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      value: "",
      x: req.coordinate.x,
      y: req.coordinate.y,
    }),
  })
    .then((response) => {
      if (!response.ok) {
        throw new Error(`Request failed: ${response.status}`)
      }

      return response.json()
    })
    .then((data) => {
      return {
        type: "add node",
        node: data.node,
      }
    })

export const fetchGraph = async (): Promise<MidiAction> =>
  fetch("/api/graph/")
    .then((response) => response.json())
    .then((data) => {
      const g = new Graph<string>()
      data.nodes.forEach((node) => {
        g.addNode(node.nodeId, node.value, { x: node.x, y: node.y })
      })

      data.edges.forEach((edge) => {
        g.getNode(edge.fromNodeId)?.addNeighbor(edge.toNodeId, edge.weight)
      })

      return { type: "load graph", graph: g }
    })
