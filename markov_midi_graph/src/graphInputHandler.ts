


export const handleGraphCmds = async (key: string) => {
    if ((key == "d" || key == "D") && selectedNodeId > -1) {
      console.log(`delete the node ${selectedNodeId}`)
      //setSelectedNodeId(-1)
      await fetch(`api/nodes/${selectedNodeId}`, {
        method: "DELETE",
      }).then((resolved, rejected) => {
        dispatch({ type: "delete node", nodeId: selectedNodeId })
      })
    }
  }


