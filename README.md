# Mojo Poker

I'm just going to use this for notes right now.

To-Do For `rank_decider.sv`:
- Realizing now that I can't just not mark trips as not pairs because what if there are two trips, then thats a full house so need to fix that
- Change output to be a 5-length vector with depth-4 so I can accurately represent the results for a full house
- Of course write a testbench in Verilator and try to synthesize the module to see where it stands for clock speed right now
