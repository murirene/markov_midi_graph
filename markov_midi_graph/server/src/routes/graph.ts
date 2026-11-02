import { Router } from "express"
import { getGraph, addNode, deleteNode } from "../db/graph.ts"

export const graphRouter = Router()

graphRouter.get("/graph/", async (_req, res) => {
  const graph = await getGraph()
  res.json(graph)
})

graphRouter.post("/nodes", async (req, res) => {
  const { value, x, y } = req.body
  if (x == undefined || y == undefined) {
    res.status(400).json({ error: `${x} ${y} must be finite numbers` })
    return
  }

  const node = await addNode(value, x, y)
  res.status(201).json({ node })
})

graphRouter.delete("/nodes/:nodeId", async (req, res) => {
  const nodeId = Number(req.params.nodeId)
  if (!Number.isSafeInteger(nodeId) && nodeId < 0) {
    res.status(400).json({ error: `Invalid node id=${nodeId}` })
    return
  }
  
  const result = await deleteNode(nodeId)

  if ( result == null ){
    res.status(404)
    return 
  }

  res.status(204).json({...result})
})
