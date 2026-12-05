import { useEffect, useReducer, useRef, useState } from "react"
import { forceSimulation, forceCollide, type Simulation } from "d3-force"
import graphReducer from "./graphReducer"
import Graph from "./datastructure/Graph"
import Note from "./Note.tsx"
import { type Coordinate } from "./datastructure/Node"
import { handleGraphCmds } from "./graphInputHandler.ts"
import { createNode, fetchGraph } from "./graphServerHandler.ts"

type DisplayNode = {
  nodeId: number
  x: number
  y: number
}

export function MusicView() {
  const [viewWidth, setViewWidth] = useState<number>(window.innerWidth)
  const [viewHeight, setViewHeight] = useState<number>(window.innerHeight)
  const [selectedNodeId, setSelectedNodeId] = useState<number>(-1)
  const [displayNodes, setDisplayNodes] = useState<Map<number, Coordinate>>(
    new Map(),
  )
  const svgRef = useRef<SVGSVGElement | null>(null)
  const simulationRef = useRef<Simulation<DisplayNode, undefined> | null>(null)
  const [viewColor] = useState<number>(0)

  const [state, dispatch] = useReducer(graphReducer, {}, () => {
    const g = new Graph<string>()
    return { midiGraph: g }
  })

  // loads initial graph
  useEffect(() => {
    fetchGraph()
      .then((loadGraphAction) => {
        dispatch(loadGraphAction)
      })
      .catch((err) => {
        console.log(`failed to load graph ${err.message}`)
      })
  }, [])

  // detect user delete commands
  useEffect(() => {
    const keyEventHandler = (keyCmd) => {
      handleGraphCmds(keyCmd.key)
    }

    // listen to special editor commands
    // 'd' + selected node means delete
    window.addEventListener("keydown", keyEventHandler)

    return () => window.removeEventListener("keydown", keyEventHandler)
  }, [selectedNodeId])

  // add and dislodge resize listeners for window changes
  useEffect(() => {
    const handleViewResize = () => {
      setViewWidth(window.innerWidth)
      setViewHeight(window.innerHeight)
    }

    handleViewResize()
    window.addEventListener("resize", handleViewResize)

    return () => {
      window.removeEventListener("resize", handleViewResize)
    }
  }, [])

  // kickoff re-simulation when the window is resized
  useEffect(() => {
    if (simulationRef.current == null) return

    simulationRef.current.alpha(1).restart()
  }, [viewWidth, viewHeight])

  // Create the collision simulation when this component mounts
  useEffect(() => {
    simulationRef.current = forceSimulation<DisplayNode>([])
      .force("collide", forceCollide(55))
      .on("tick", () => {
        const svg = svgRef.current
        if (svg == null) return

        const nodes = simulationRef.current?.nodes() ?? []
        const xMin = 50
        const yMin = 50
        const xMax = svg.width.baseVal.value - 50
        const yMax = svg.height.baseVal.value - 50

        for (let n of nodes) {
          if (n.x < xMin) n.x = xMin
          if (n.x > xMax) n.x = xMax
          if (n.y < yMin) n.y = yMin
          if (n.y > yMax) n.y = yMax
        }

        setDisplayNodes(
          new Map<number, Coordinate>(
            nodes.map(({ nodeId, x, y }) => [nodeId, { x, y }]),
          ),
        )
      })

    return () => {
      simulationRef.current?.stop()
    }
  }, [])

  // when the graph updateas, apply the collision force
  useEffect(() => {
    if (simulationRef.current === null) return

    const midiNodes = state.midiGraph
      .getNodes()
      .map(({ nodeId, coordinate }) => ({ nodeId, ...coordinate }))

    const simNodeMap = new Map<number, DisplayNode>(
      (simulationRef.current?.nodes() ?? []).map((simNode) => [
        simNode.nodeId,
        simNode,
      ]),
    )

    const updatedSimNodes = midiNodes.map((node) => {
      if (!simNodeMap.has(node.nodeId)) {
        return node
      }

      return simNodeMap.get(node.nodeId) ?? node
    })

    simulationRef.current.nodes(updatedSimNodes).alpha(1).restart()
  }, [state.midiGraph])

  return (
    <svg
      ref={svgRef}
      width={viewWidth}
      height={viewHeight}
      style={{ display: "block" }}
    >
      <rect
        x="0"
        y="0"
        width={viewWidth}
        height={viewHeight}
        fill={`hsl(${viewColor}, 100%, 50%)`}
        onClick={async (event) => {
          dispatch(
            await createNode({
              coordinate: { x: event.clientX, y: event.clientY },
            }),
          ).catch((err) => console.log(`failed to create node ${err.message}`))
          console.log("rect was clicked")
        }}
      />
      {state.midiGraph.getNodes().map((n) => (
        <Note
          key={n.nodeId}
          coordinate={{ ...(displayNodes.get(n.nodeId) ?? n.coordinate) }}
          onSelected={() => setSelectedNodeId(n.nodeId)}
          isSelected={selectedNodeId === n.nodeId}
          onPointerDown={(e) =>
            console.log(`mouse on ${n.nodeId} (${e.clientX}, ${e.clientY})`)
          }
        />
      ))}
    </svg>
  )
}
