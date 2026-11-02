import { query } from "./pool.ts"
import type { Node } from "@shared/apiTypes.ts"

export type Edge = {
  edgeId: number
  toNodeId: number
  fromNodeId: number
  weight: number
}

export type getGraphResponse = {
  nodes: Node[]
  edges: Edge[]
}

export async function getGraph(): Promise<getGraphResponse> {
  const nodePr = query("SELECT node_id, value, x, y FROM node")
  const edgePr = query(
    "SELECT edge_id, from_node_id, to_node_id, weight FROM edge",
  )

  return Promise.all([nodePr, edgePr]).then(([nodes, edges]) => {
    const n = nodes.rows.map((r) => ({
      nodeId: r.node_id,
      value: r.value,
      x: r.x,
      y: r.y,
    }))
    const e = edges.rows.map((r) => ({
      edgeId: r.edge_id,
      toNodeId: r.to_node_id,
      fromNodeId: r.from_node_id,
      weight: r.weight,
    }))

    return { nodes: n, edges: e }
  })
}

export async function deleteNode(nodeId: number): Promise<Node | null> {
  const result = await query("DELETE FROM node WHERE node_id=$1 RETURNING node_id as \"nodeId\", value, x, y", [nodeId])
  
  if(result == null) return null

  return {nodeId: result.rows[0].nodeId, value: result.rows[0].value, x: result.rows[0].x, y: result.rows[0].y}
}

export async function addNode(
  value: string | null,
  x: number,
  y: number,
): Promise<Node> {
  const result = await query(
    "INSERT into node (value, x, y) values ($1, $2, $3) RETURNING * ",
    [value, x, y],
  )

  return {
    nodeId: result.rows[0].node_id,
    value: result.rows[0].value,
    x: result.rows[0].x,
    y: result.rows[0].y,
  }
}
