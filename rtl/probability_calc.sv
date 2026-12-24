import poker_pkg::*;

module probability_calc (
    input logic clk,
    input logic rst_n,
    input logic enable,
    input card_t first_hole_card,
    input card_t second_hole_card,
    input deck_t current_deck,
    input logic [2:0] head_count,

    output logic [12:0] equity,
    output logic done
);

deck_t deck;

typedef enum logic [1:0] {
    IDLE,
    DEAL,
    SCORE,
    RECORD
} state_t;

state_t state;
state_t next_state;

logic [13:0] trial_count;

// Task: make scorer module

always_ff @(posedge clk or negedge rst_n) begin 
    if (!rst_n) begin 
        state <= IDLE;
    end else begin 
        state <= next_state;
    end
end

always_ff @(posedge clk or negedge rst_n) begin 
    if (!rst_n) begin 
        done <= 0;
        trial_count <= '0;
    end else if (state == RECORD) begin 
        trial_count <= trial_count + 1;
        done <= next_state == IDLE ? 1 : 0;
    end
end

always_comb begin 
    next_state = state;
    trial_count = 0;
    case(state) 
        IDLE : next_state = enable ? DEAL : IDLE;
        DEAL : next_state = enable ? SCORE : IDLE;
        // Score will come from the input of future score module
        RECORD : next_state = trial_count < 13'd9999 && enable ? DEAL : IDLE;
        default : next_state = IDLE;
    endcase
end
endmodule