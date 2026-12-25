import poker_pkg::*;

module rank_decider(
    input logic clk,
    input logic rst_n,
    input logic valid,
    input deck_t deck,

    output rank_t rank,
    output logic[12:0] best_hand,
    output logic done
);

logic[2:0] curr_valid;

logic [12:0] rank_mask;
logic [12:0] rank_count [0:2];
logic [3:0] suit_count [0:2];
logic [9:0] category_mask;
logic [12:0] pair_mask;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        curr_valid[0] <= 0;
    end else begin
        curr_valid[0] <= valid;

        rank_mask <= deck.spades | deck.clubs | deck.hearts | deck.diamonds;

        rank_count[12] <= deck.spades[12] + deck.clubs[12] + deck.hearts[12] + deck.diamonds[12];
        rank_count[11] <= deck.spades[11] + deck.clubs[11] + deck.hearts[11] + deck.diamonds[11];
        rank_count[10] <= deck.spades[10] + deck.clubs[10] + deck.hearts[10] + deck.diamonds[10];
        rank_count[9] <= deck.spades[9] + deck.clubs[9] + deck.hearts[9] + deck.diamonds[9];
        rank_count[8] <= deck.spades[8] + deck.clubs[8] + deck.hearts[8] + deck.diamonds[8];
        rank_count[7] <= deck.spades[7] + deck.clubs[7] + deck.hearts[7] + deck.diamonds[7];
        rank_count[6] <= deck.spades[6] + deck.clubs[6] + deck.hearts[6] + deck.diamonds[6];
        rank_count[5] <= deck.spades[5] + deck.clubs[5] + deck.hearts[5] + deck.diamonds[5];
        rank_count[4] <= deck.spades[4] + deck.clubs[4] + deck.hearts[4] + deck.diamonds[4];
        rank_count[3] <= deck.spades[3] + deck.clubs[3] + deck.hearts[3] + deck.diamonds[3];
        rank_count[2] <= deck.spades[2] + deck.clubs[2] + deck.hearts[2] + deck.diamonds[2];
        rank_count[1] <= deck.spades[1] + deck.clubs[1] + deck.hearts[1] + deck.diamonds[1];
        rank_count[0] <= deck.spades[1] + deck.clubs[1] + deck.hearts[1] + deck.diamonds[1];

        suit_count[3] <= $countones(deck.diamonds);
        suit_count[2] <= $countones(deck.hearts);
        suit_count[1] <= $countones(deck.spades);
        suit_count[0] <= $countones(deck.clubs);
    end
end

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        curr_valid[1] <= 0;
    end else begin
        curr_valid[1] <= curr_valid[0];

        category_mask[0] <= 1; // Automatically set the high card bit

        // Check for pair
        if (rank_count[12] == 2 || rank_count[11] == 2 || rank_count[10] == 2 || rank_count[9] == 2 || rank_count[8] == 2 || rank_count[7] == 2 || rank_count[6] == 2 || rank_count[5] == 2 ||
            rank_count[4] == 2 || rank_count[3] == 2 || rank_count[2] == 2 || rank_count[1] == 2 || rank_count[0] == 2) begin

            // Log every pair in a bit mask for best pair if 1+ opponents has a better pair
            // Also used to decide if there is a two-pair
            if (rank_count[12] == 2) begin
                pair_mask[12] <= 1;
            end

            if (rank_count[11] == 2) begin
                pair_mask[11] <= 1;
            end

            if (rank_count[10] == 2) begin
                pair_mask[10] <= 1;
            end

            if (rank_count[9] == 2) begin
                pair_mask[9] <= 1;
            end

            if (rank_count[8] == 2) begin
                pair_mask[8] <= 1;
            end

            if (rank_count[7] == 2) begin
                pair_mask[7] <= 1;
            end

            if (rank_count[6] == 2) begin
                pair_mask[6] <= 1;
            end

            if (rank_count[5] == 2) begin
                pair_mask[5] <= 1;
            end

            if (rank_count[4] == 2) begin
                pair_mask[4] <= 1;
            end

            if (rank_count[3] == 2) begin
                pair_mask[3] <= 1;
            end

            if (rank_count[2] == 2) begin
                pair_mask[2] <= 1;
            end

            if (rank_count[1] == 2) begin
                pair_mask[1] <= 1;
            end

            if (rank_count[0] == 2) begin
                pair_mask[0] <= 1;
            end

            category_mask[1] <= 1;
        end else begin
            category_mask[1] <= 0;
        end

        // Check for trips
        if (rank_count[12] == 3 || rank_count[11] == 3 || rank_count[10] == 3 || rank_count[9] == 3 || rank_count[8] == 3 || rank_count[7] == 3 || rank_count[6] == 3 || rank_count[5] == 3 ||
            rank_count[4] == 3 || rank_count[3] == 3 || rank_count[2] == 3 || rank_count[1] == 3 || rank_count[0] == 3) begin

            category_mask[3] <= 1;
        end else begin
            category_mask[3] <= 0;
        end

        // Check straight
        casez(rank_mask)
            13'b11111????????, 13'b?11111???????, 13'b??11111??????, 13'b???11111?????,
            13'b????11111????, 13'b?????11111???, 13'b??????11111??, 13'b???????11111?,
            13'b????????11111, 13'b1????????1111 : category_mask[4] <= 1;
            default : category_mask[4] <= 0;
        endcase

        // Check flush
        if (suit_count[3] >= 3'd5 || suit_count[2] >= 3'd5 || suit_count[1] >= 3'd5 || suit_count[0] >= 3'd5) begin
            category_mask[5] <= 1;
        end

        // Check quads
        if (rank_count[12] == 4 || rank_count[11] == 4 || rank_count[10] == 4 || rank_count[9] == 4 || rank_count[8] == 4 || rank_count[7] == 4 || rank_count[6] == 4 || rank_count[5] == 4 ||
            rank_count[4] == 4 || rank_count[3] == 4 || rank_count[2] == 4 || rank_count[1] == 4 || rank_count[0] == 4) begin

            category_mask[7] <= 1;
        end
    end
end

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        curr_valid[2] <= 0;
    end else begin
        curr_valid[2] <= curr_valid[1];

        // Check for two pair
        if ($countones(pair_mask) > 1) begin
            category_mask[2] <= 1;
        end else begin
            category_mask[2] <= 0;
        end

        // Check for full house
        if (category_mask[1] && category_mask[3]) begin
            category_mask[6] <= 1;
        end else begin
            category_mask[6] <= 0;
        end

        // Checking for straight flushes
        if (category_mask[4] && category_mask[5]) begin

            casez(rank_mask)
                13'b011111??????? : category_mask[8] <= deck.spades[11:7] == '1 || deck.clubs[11:7] == '1 || deck.diamonds[11:7] == '1 || deck.hearts[11:7] == '1 ? 1 : 0;
                13'b0011111?????? : category_mask[8] <= deck.spades[10:6] == '1 || deck.clubs[10:6] == '1 || deck.diamonds[10:6] == '1 || deck.hearts[10:6] == '1 ? 1 : 0;
                13'b00011111????? : category_mask[8] <= deck.spades[9:5] == '1 || deck.clubs[9:5] == '1 || deck.diamonds[9:5] == '1 || deck.hearts[9:5] == '1 ? 1 : 0;
                13'b000011111???? : category_mask[8] <= deck.spades[8:4] == '1 || deck.clubs[8:4] == '1 || deck.diamonds[8:4] == '1 || deck.hearts[8:4] == '1 ? 1 : 0;
                13'b0000011111??? : category_mask[8] <= deck.spades[7:3] == '1 || deck.clubs[7:3] == '1 || deck.diamonds[7:3] == '1 || deck.hearts[7:3] == '1 ? 1 : 0;
                13'b00000011111?? : category_mask[8] <= deck.spades[6:2] == '1 || deck.clubs[6:2] == '1 || deck.diamonds[6:2] == '1 || deck.hearts[6:2] == '1 ? 1 : 0;
                13'b000000011111? : category_mask[8] <= deck.spades[5:1] == '1 || deck.clubs[5:1] == '1 || deck.diamonds[5:1] == '1 || deck.hearts[5:1] == '1 ? 1 : 0;
                13'b0000000011111 : category_mask[8] <= deck.spades[4:0] == '1 || deck.clubs[4:0] == '1 || deck.diamonds[4:0] == '1 || deck.hearts[4:0] == '1 ? 1 : 0;
                // Concatenate to check for a five high straight flush
                13'b1000000001111 : category_mask[8] <= {deck.spades[12], deck.spades[3:0]} == '1 || {deck.clubs[12], deck.clubs[3:0]} == '1 || {deck.diamonds[12], deck.diamonds[3:0]} == '1 || {deck.hearts[12], deck.hearts[3:0]} == '1 ? 1 : 0;
                default : category_mask[8] <= 0;
            endcase

            // This is specfic for royal flushes
            if (rank_mask[12:8] == '1 && (deck.spades[12:8] == '1 || deck.clubs[12:8] == '1 || deck.diamonds[12:8] == '1 || deck.hearts[12:8] == '1)) begin
                category_mask[9] <= 1;
            end else begin
                category_mask[9] <= 0;
            end
        end
    end
end

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        done <= 0;
    end else begin
        done <= curr_valid[2];

        casez(category_mask)
            10'b1????????? : begin
                rank <= ROYAL_FLUSH;
                best_hand <= 13'b1111100000000;
            end
            10'b01???????? : begin
                rank <= STRAIGHT_FLUSH;

                casez(rank_mask)
                    13'b011111??????? : best_hand <= deck.spades[11:7] == '1 || deck.clubs[11:7] == '1 || deck.diamonds[11:7] == '1 || deck.hearts[11:7] == '1 ? 13'b0111110000000;
                    13'b0011111?????? : category_mask[8] <= deck.spades[10:6] == '1 || deck.clubs[10:6] == '1 || deck.diamonds[10:6] == '1 || deck.hearts[10:6] == '1 ? 1 : 0;
                    13'b00011111????? : category_mask[8] <= deck.spades[9:5] == '1 || deck.clubs[9:5] == '1 || deck.diamonds[9:5] == '1 || deck.hearts[9:5] == '1 ? 1 : 0;
                    13'b000011111???? : category_mask[8] <= deck.spades[8:4] == '1 || deck.clubs[8:4] == '1 || deck.diamonds[8:4] == '1 || deck.hearts[8:4] == '1 ? 1 : 0;
                    13'b0000011111??? : category_mask[8] <= deck.spades[7:3] == '1 || deck.clubs[7:3] == '1 || deck.diamonds[7:3] == '1 || deck.hearts[7:3] == '1 ? 1 : 0;
                    13'b00000011111?? : category_mask[8] <= deck.spades[6:2] == '1 || deck.clubs[6:2] == '1 || deck.diamonds[6:2] == '1 || deck.hearts[6:2] == '1 ? 1 : 0;
                    13'b000000011111? : category_mask[8] <= deck.spades[5:1] == '1 || deck.clubs[5:1] == '1 || deck.diamonds[5:1] == '1 || deck.hearts[5:1] == '1 ? 1 : 0;
                    13'b0000000011111 : category_mask[8] <= deck.spades[4:0] == '1 || deck.clubs[4:0] == '1 || deck.diamonds[4:0] == '1 || deck.hearts[4:0] == '1 ? 1 : 0;
                endcase
            end
        endcase
    end
end

endmodule
