for {set idx 0} {$idx < 8} {incr idx} {
    if {$idx < 2} {
        add_cells_to_pblock [get_pblocks pblock_3] [get_cells -quiet -hier [format "*dpuCells_%d*" $idx]]
    } elseif {$idx < 5} {
        add_cells_to_pblock [get_pblocks pblock_1] [get_cells -quiet -hier [format "*dpuCells_%d*" $idx]]
    } else {
        add_cells_to_pblock [get_pblocks pblock_2] [get_cells -quiet -hier [format "*dpuCells_%d*" $idx]]
    }
}