import poker_pkg::*;

module rank_decider(
    input logic clk,
    input logic rst_n,
    input logic valid,
    input deck_t deck,

    output rank_t rank,
    output logic[4:0][3:0] best_five,
    output logic done
);

logic[3:0] curr_valid;

logic [12:0] rank_mask;
logic [12:0][2:0] rank_count;
logic [3:0] suit_count;
logic [9:0] category_mask;
logic [12:0] pair_mask;
logic [12:0] trip_mask;
logic [12:0] quad_mask;
logic [12:0] straight_mask;
logic [12:0] straight_flush_mask;
logic [12:0] flush_13;

// Pipeline Stage 1: Build masks, count how many of a card are avaliable and see if there are 5 or more of the same suit

always_ff @(posedge clk) begin
    if (!rst_n) begin
        curr_valid[0] <= 0;
    end else begin
        curr_valid[0] <= valid;
    end
end


deck_t deck_s1;
always_ff @(posedge clk) begin
    // Pipeline register
    deck_s1 <= deck;

    rank_mask <= deck.spades | deck.clubs | deck.hearts | deck.diamonds; // Get all unique avaliable cards

    // Get the how many of a unique card is avaliable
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
    rank_count[0] <= deck.spades[0] + deck.clubs[0] + deck.hearts[0] + deck.diamonds[0];

    // Pruning the $countones as doing so reduces logic levels
    suit_count <= {$countones(deck.diamonds) >= 5, $countones(deck.hearts) >= 5, $countones(deck.spades) >= 5, $countones(deck.clubs) >= 5};
end

// Pipeline Stage 2: Compute the easiest categories (high card, pair, trips, quads, straight, flush) from info obtained from the previous stage

always_ff @(posedge clk) begin
    if (!rst_n) begin
        curr_valid[1] <= 0;
    end else begin
        curr_valid[1] <= curr_valid[0];
    end
end

logic [12:0] rank_mask_s2;
always_ff @(posedge clk) begin
    rank_mask_s2 <= rank_mask;

    category_mask[0] <= 1; // Automatically set the high card bit

    // Check for pair
    if (rank_count[12] == 2 || rank_count[11] == 2 || rank_count[10] == 2 || rank_count[9] == 2 || rank_count[8] == 2 || rank_count[7] == 2 || rank_count[6] == 2 || rank_count[5] == 2 ||
        rank_count[4] == 2 || rank_count[3] == 2 || rank_count[2] == 2 || rank_count[1] == 2 || rank_count[0] == 2) begin

        // Log every pair in a bit mask for best pair if 1+ opponents has a better pair
        // Also used to decide if there is a two-pair
        for (int i = 0; i <= 12; i++) begin
            if (rank_count[i] == 2) begin
                pair_mask[i] <= 1;
            end else begin
                pair_mask[i] <= 0;
            end
        end

        category_mask[1] <= 1;
    end else begin
        category_mask[1] <= 0;
        pair_mask <= '0;
    end

    // Check for trips
    if (rank_count[12] == 3 || rank_count[11] == 3 || rank_count[10] == 3 || rank_count[9] == 3 || rank_count[8] == 3 || rank_count[7] == 3 || rank_count[6] == 3 || rank_count[5] == 3 ||
        rank_count[4] == 3 || rank_count[3] == 3 || rank_count[2] == 3 || rank_count[1] == 3 || rank_count[0] == 3) begin

        // Keep track of trips for full house and best trips purposes
        for (int i = 0; i <= 12; i++) begin
            if (rank_count[i] == 3) begin
                trip_mask[i] <= 1;
            end else begin
                trip_mask[i] <= 0;
            end
        end

        category_mask[3] <= 1;
    end else begin
        category_mask[3] <= 0;
        trip_mask <= '0;
    end

    // Check straight
    case (5'b11111)
        rank_mask[12:8], rank_mask[11:7],
        rank_mask[10:6], rank_mask[9:5],
        rank_mask[8:4], rank_mask[7:3],
        rank_mask[6:2], rank_mask[5:1],
        rank_mask[4:0], {rank_mask[12], rank_mask[3:0]} : begin

            // Find the high card of each straight and log it
            for (int i = 12; i >= 4; i--) begin
                if (rank_mask[i -: 5] == '1) begin
                    straight_mask[i] <= 1;
                end else begin
                    straight_mask[i] <= 0;
                end
            end

            if ({rank_mask[12], rank_mask[3:0]} == '1) begin
                straight_mask[3] <= 1;
            end else begin
                straight_mask[3] <= 0;
            end

            category_mask[4] <= 1;
        end
        default : begin
            straight_mask <= '0;
            category_mask[4] <= 0;
        end
    endcase

    // Check flush
    if (suit_count[3] || suit_count[2] || suit_count[1] || suit_count[0]) begin
        unique case(1'b1) // Using unique case so make this just 4 seperate registers so its O(1) as only one of them can be true
            suit_count[3] : flush_13 <= deck_s1.diamonds;
            suit_count[2] : flush_13 <= deck_s1.hearts;
            suit_count[1] : flush_13 <= deck_s1.spades;
            suit_count[0] : flush_13 <= deck_s1.clubs;
        endcase
        category_mask[5] <= 1;
    end else begin
        category_mask[5] <= 0;
        flush_13 <= '0;
    end

    // Check quads
    if (rank_count[12] == 4 || rank_count[11] == 4 || rank_count[10] == 4 || rank_count[9] == 4 || rank_count[8] == 4 || rank_count[7] == 4 || rank_count[6] == 4 || rank_count[5] == 4 ||
        rank_count[4] == 4 || rank_count[3] == 4 || rank_count[2] == 4 || rank_count[1] == 4 || rank_count[0] == 4) begin

        for (int i = 0; i <= 12; i++) begin
            if (rank_count[i] == 4) begin
                quad_mask[i] <= 1;
            end else begin
                quad_mask[i] <= 0;
            end
        end

        category_mask[7] <= 1;
    end else begin
        category_mask[7] <= 0;
        quad_mask <= '0;
    end
end

// Pipeline Stage 3: Based on previous information obtained (flushes, straights, etc.), build the remaining categories and also build masks for later use

always_ff @(posedge clk) begin
    if (!rst_n) begin
        curr_valid[2] <= 0;
    end else begin
        curr_valid[2] <= curr_valid[1];
    end
end

logic [12:0] pair_mask_s3;
logic [9:0] category_mask_s3;
logic [12:0] trip_mask_s3;
logic [12:0] straight_mask_s3;
logic [12:0] flush_13_s3;
logic [12:0] rank_mask_s3;
logic [12:0] quad_mask_s3;
always_ff @(posedge clk) begin
    automatic logic straight_flush_detected = 0;
    pair_mask_s3 <= pair_mask;
    category_mask_s3 <= category_mask;
    trip_mask_s3 <= trip_mask;
    straight_mask_s3 <= straight_mask;
    flush_13_s3 <= flush_13;
    rank_mask_s3 <= rank_mask_s2;
    quad_mask_s3 <= quad_mask;

    // Check for two pair
    if ($countones(pair_mask) > 1) begin
        category_mask_s3[2] <= 1;
    end else begin
        category_mask_s3[2] <= 0;
    end

    // Check for full house
    if (category_mask[3] && (category_mask[1] || $countones(trip_mask) > 1)) begin // Full house can either come from a set of trips and pair or 2 trips
        category_mask_s3[6] <= 1; // No need to check overlaps of pairs and trips as they don't overlap in the masks
    end else begin
        category_mask_s3[6] <= 0;
    end

    // Checking for straight flushes
    if (category_mask[4] && category_mask[5]) begin
        for (int i = 11; i >= 4; i--) begin
            if (straight_mask[i] && flush_13[i-:5] == '1) begin
                straight_flush_mask[i] <= 1;
                straight_flush_detected = 1;
            end else begin
                straight_flush_mask[i] <= 0;
            end
        end

        if (straight_mask[3] && {flush_13[12], flush_13[3:0]} == '1) begin
            straight_flush_mask[3] <= 1;
            straight_flush_detected = 1;
        end else begin
            straight_flush_mask[3] <= 0;
        end
        
        category_mask_s3[8] <= straight_flush_detected; 
        
        // This is specfic for royal flushes
        if (straight_mask[12] && flush_13[12:8] == '1) begin
            category_mask_s3[9] <= 1;
        end else begin
            category_mask_s3[9] <= 0;
        end
    end else begin
        category_mask_s3[9:8] <= '0;
        straight_flush_mask <= 0;
    end
end

// Pipeline Stage 4: Compute each possible rank cards of 5

always_ff @(posedge clk) begin
    if (!rst_n) begin
        curr_valid[3] <= 0;
    end else begin
        curr_valid[3] <= curr_valid[2];
    end
end

logic [4:0][3:0] high_five;
logic [4:0][3:0] pair_five;
logic [4:0][3:0] two_pair_five;
logic [4:0][3:0] trip_five;
logic [4:0][3:0] straight_five;
logic [4:0][3:0] flush_five;
logic [4:0][3:0] full_house_five;
logic [4:0][3:0] quad_five;
logic [4:0][3:0] straight_flush_five;
logic [4:0][3:0] royal_flush_five;
logic [9:0] category_mask_s4;
always_ff @(posedge clk) begin
    automatic logic [1:0] full_found = '0;
    automatic logic[4:0] flush_found = '0;
    automatic logic[1:0] trip_found = '0;
    automatic logic[2:0] two_pair_found = '0;
    automatic logic [1:0] two_pairs_inc = '0; // Used for getting two pair kickers, this allows for kickers to be correctly computed even when the kicker is a part of another pair on board
    automatic logic[2:0] pair_found = '0;
    automatic logic[4:0] high_found = '0;
    
    // Default values
    high_five <= '0;
    pair_five <= '0;
    two_pair_five <= '0;
    trip_five <= '0;
    straight_five <= '0;
    flush_five <= '0;
    full_house_five <= '0;
    quad_five <= '0;
    straight_flush_five <= '0;
    
    category_mask_s4 <= category_mask_s3; // Register as needed for last stage
    
    // Royal flush
    royal_flush_five <= {4'd14, 4'd13, 4'd12, 4'd11, 4'd10};
    
    // Calculate straight flush hand
    for (int i = 11; i >= 3; i--) begin
        if (straight_flush_mask[i]) begin
            straight_flush_five <= {4'(i + 2), 4'(i + 1), 4'(i), 4'(i - 1), 4'(i - 2)};
            break;
        end
    end
    
    // Calculate quads hand
    for (int i = 12; i >= 0; i--) begin
        if (quad_mask_s3[i]) begin
            quad_five[4:1] <= {4{4'(i + 2)}};
            break;
        end
    end
    
    // Calculate quads kicker
    for (int i = 12; i >= 0; i--) begin
        if (quad_mask_s3[i] != rank_mask_s3[i]) begin
            quad_five[0] <= 4'(i + 2);
            break;
        end
    end
    
    // Full house calculation
    if ($countones(trip_mask_s3) > 1) begin // If 
        for (int i = 12; i >= 0; i--) begin
            if (!full_found[1]) begin
                if (trip_mask_s3[i]) begin
                    full_house_five[4:2] <= {3{4'(i + 2)}};
                    full_found[1] = 1;
                end
            end else if (!full_found[0]) begin
                if (trip_mask_s3[i]) begin
                    full_house_five[1:0] <= {2{4'(i + 2)}};
                    full_found[0] = 1;
                end
            end
        end
    end else begin
        for (int i = 12; i >= 0; i--) begin
            if (!full_found[1]) begin
                if (trip_mask_s3[i]) begin
                    full_house_five[4:2] <= {3{4'(i + 2)}};
                    full_found[1] = 1;
                end
            end
        end

        for (int i = 12; i >= 0; i--) begin
            if (!full_found[0]) begin
                if (pair_mask_s3[i]) begin
                    full_house_five[1:0] <= {2{4'(i + 2)}};
                    full_found[0] = 1;
                end
            end
        end
    end

    // Calculate flush hand
    for (int i = 12; i >= 0; i--) begin
        if (flush_13_s3[i]) begin
            if (!flush_found[4]) begin
                flush_five[4] <= 4'(i + 2);
                flush_found[4] = 1;
            end else if (!flush_found[3]) begin
                flush_five[3] <= 4'(i + 2);
                flush_found[3] = 1;
            end else if (!flush_found[2]) begin
                flush_five[2] <= 4'(i + 2);
                flush_found[2] = 1;
            end else if (!flush_found[1]) begin
                flush_five[1] <= 4'(i + 2);
                flush_found[1] = 1;
            end else if (!flush_found[0]) begin
                flush_five[0] <= 4'(i + 2);
                flush_found[0] = 1;
            end
        end
    end
    
    // Calculate straight
    for (int i = 12; i >= 3; i--) begin
        if (straight_mask_s3[i]) begin
            straight_five <= {4'(i + 2), 4'(i + 1), 4'(i), 4'(i - 1), 4'(i - 2)};
            break;
        end
    end
    
    // Calculate trips
    for (int i = 12; i >= 0; i--) begin
        if (trip_mask_s3[i]) begin
            trip_five[4:2] <= {3{4'(i + 2)}};
            break;
        end
    end
    
    // Calculate trips kickers
    for (int i = 12; i >= 0; i--) begin
        if (trip_mask_s3[i] != rank_mask_s3[i]) begin
            if (!trip_found[1]) begin
                trip_five[1] <= 4'(i + 2);
                trip_found[1] = 1;
            end else if (!trip_found[0]) begin
                trip_five[0] <= 4'(i + 2);
                trip_found[0] = 1;
            end
        end
    end
    
    // Calculate two pair
    for (int i = 12; i >= 0; i--) begin
        if (pair_mask_s3[i]) begin
            if (!two_pair_found[2]) begin
                two_pair_five[4:3] <= {2{4'(i + 2)}};
                two_pair_found[2] = 1;
            end else if (!two_pair_found[1]) begin
                two_pair_five[2:1] <= {2{4'(i + 2)}};
                two_pair_found[1] = 1;
            end
        end
    end
    
    // Find two pair kickers
    for (int i = 12; i >= 0; i--) begin
        if (!two_pair_found[0]) begin
            if (pair_mask_s3[i]) begin
                two_pairs_inc = two_pairs_inc + 1;
                if (two_pairs_inc == 2'd3) begin
                    two_pair_five[0] <= 4'(i + 2);
                    two_pair_found[0] = 1;
                end
            end else if (rank_mask_s3[i] != pair_mask_s3[i]) begin
                two_pair_five[0] <= 4'(i + 2);
                two_pair_found[0] = 1;
            end
        end
    end
    
    // Compute pair
    for (int i = 12; i >= 0; i--) begin
        if (pair_mask_s3[i]) begin
            pair_five[4:3] <= {2{4'(i + 2)}};
            break;
        end
    end
    
    // Compute pair kickers
    for (int i = 12; i >= 0; i--) begin
        if (pair_mask_s3[i] != rank_mask_s3[i]) begin
            if (!pair_found[2]) begin
                pair_five[2] <= 4'(i + 2);
                pair_found[2] = 1;
            end else if (!pair_found[1]) begin
                pair_five[1] <= 4'(i + 2);
                pair_found[1] = 1;
            end else if (!pair_found[0]) begin
                pair_five[0] <= 4'(i + 2);
                pair_found[0] = 1;
            end
        end
    end
    
    // Calculate for high card
    for (int i = 12; i >= 0; i--) begin
        if (rank_mask_s3[i]) begin
            if (!high_found[4]) begin
                high_five[4] <= 4'(i + 2);
                high_found[4] = 1;
            end else if (!high_found[3]) begin
                high_five[3] <= 4'(i + 2);
                high_found[3] = 1;
            end else if (!high_found[2]) begin
                high_five[2] <= 4'(i + 2);
                high_found[2] = 1;
            end else if (!high_found[1]) begin
                high_five[1] <= 4'(i + 2);
                high_found[1] = 1;
            end else if (!high_found[0]) begin
                high_five[0] <= 4'(i + 2);
                high_found[0] = 1;
            end
        end
    end
end

// Pipeline Stage 5: Register best hands based on best rank
always_ff @(posedge clk) begin
    if (!rst_n) begin
        done <= 0;
    end else begin
        done <= curr_valid[3];
    end
end

always_ff @(posedge clk) begin
    rank <= HIGH_CARD;
    best_five <= '0;
    case(1'b1)
        category_mask_s4[9] : begin
            rank <= ROYAL_FLUSH;
            best_five <= royal_flush_five;
        end
        category_mask_s4[8] : begin
            rank <= STRAIGHT_FLUSH;
            best_five <= straight_flush_five;
        end
        category_mask_s4[7] : begin
            rank <= QUADS;
            best_five <= quad_five;
        end
        category_mask_s4[6] : begin
            rank <= FULL_HOUSE;
            best_five <= full_house_five;
        end
        category_mask_s4[5] : begin
            rank <= FLUSH;
            best_five <= flush_five;
        end
        category_mask_s4[4] : begin
            rank <= STRAIGHT;
            best_five <= straight_five;
        end
        category_mask_s4[3] : begin
            rank <= TRIPS;
            best_five <= trip_five;
        end
        category_mask_s4[2] : begin
            rank <= TWO_PAIR;
            best_five <= two_pair_five;
        end
        category_mask_s4[1] : begin
            rank <= PAIR;
            best_five <= pair_five;
        end
        category_mask_s4[0] : begin
            rank <= HIGH_CARD;
            best_five <= high_five;
        end
    endcase
end
endmodule
