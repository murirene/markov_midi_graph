import { Router } from "express"
import { getGraph, addNode } from "../db/graph.ts"

export const graphRouter = Router()

graphRouter.get("/graph/", async (_req, res) => {
  const graph = await getGraph()
  res.json(graph)
})

graphRouter.post("/nodes", async (req, res) => {
  const { value, x, y } = req.body
  if ( x == undefined || y == undefined ) {
    res.status(400).json({error: `${x} ${y} must be finite numbers`})
    return
  }
  
  const node = await addNode(value, x, y)
  res.status(201).json({node})
})
