# SW-DMZ - Fase 6: copia todo el trafico de la DMZ hacia HQ-IDS (puerto espejo, eth3). Pegar en la consola del nodo.
ovs-vsctl -- --id=@p get port eth3 -- --id=@m create mirror name=ids select-all=true output-port=@p -- set bridge br0 mirrors=@m
