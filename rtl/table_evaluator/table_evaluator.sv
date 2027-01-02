import poker_pkg::*;

module table_evaluator(
    input logic clk,
    input logic rst_n,
    input logic valid,
    
    input logic[4:0][3:0] hero_cards,
    input rank_t hero_rank,
    input logic[4:0][3:0] v_one_cards,
    input rank_t v_one_rank,
    input logic[4:0][3:0] v_two_cards,
    input rank_t v_two_rank,
    input logic[4:0][3:0] v_three_cards,
    input rank_t v_three_rank,
    input logic[4:0][3:0] v_four_cards,
    input rank_t v_four_rank,
    input logic[4:0][3:0] v_five_cards,
    input rank_t v_five_rank,
    
    output logic win,
    output logic lose,
    output logic draw
);

logic lost;
logic [4:0] tie_mask;
logic curr_valid;

always_ff @(posedge clk) begin
    if (!rst_n) begin
        curr_valid <= 0;
        tie_mask <= '0;
        lost <= 1'b0;
    end else begin
        curr_valid <= valid;

        lost <= hero_rank < v_one_rank || hero_rank < v_two_rank || hero_rank < v_three_rank || hero_rank < v_four_rank || hero_rank < v_five_rank;

        tie_mask[4] <= hero_rank == v_one_rank;
        tie_mask[3] <= hero_rank == v_two_rank;
        tie_mask[2] <= hero_rank == v_three_rank;
        tie_mask[1] <= hero_rank == v_four_rank;
        tie_mask[0] <= hero_rank == v_five_rank;
    end
end


always_ff @(posedge clk) begin
    if (!rst_n) begin
        done <= 0;
    end else begin
        done <= curr_valid;
        
        unique if (lost) begin
            win <= 0;
            lose <= 1;
            draw <= 0;
        end else if (!lost && tie_mask == '0) begin
            win <= 1;
            lose <= 0;
            draw <= 0;
        end else begin
            
        end
    end
end

endmodule