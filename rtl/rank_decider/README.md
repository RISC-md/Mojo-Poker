# `rank_decider.sv` Module

## Purpose
Decide the rank and best five cards out of a given 7 cards.

Used to emulate showdown in Monte Carlo Trials and also actually evaluate showdown winners.

This is probably going to be one of the longer modules in the project as the game tree for poker is insanely large, just computing a result required me to build a 5-stage pipeline to meet the timing I wanted.

**Note: For more information about custom types below, refer to `poker.pkg`'s README.md.**

## Inputs
- `logic clk` (game clock)
- `logic rst_n` (game falling edge reset)
- `logic valid` (valid signal that controls how long a result takes to compute, since we register is for 5-stages until registering to done, it takes 5 cycles)
- `deck_t deck` (a bitmask of the current deck we are evaluating; it always only has 7 hot bits)

## Outputs
- `rank_t rank` (best rank from the 5 best cards)
- `logic[4:0][3:0] best_five` (best five cards from the seven given, its 2D to allow for comparison cards directly between players)
- `logic done` (signals that the computation is done)

## 5-Stage Pipeline
The computation of the best rank and best five cards was split into five stages as to not bottleneck the rest of the bot from the heavy computation that comes with this module. It was also done to allow for players, as they get their cards, to enter the pipeline and start computing their best rank and five cards while another player is still computing their's but are ahead in the pipeline.

Pipeline registers and a `logic[3:0] curr_valid` signal are used to ensure each player takes 5 cycles and done won't be signalled until they have gone through all of their respective computations.

### Stage 1: Build bitmasks and counts
In stage 1, the module builds the bitmasks to indicate how many unique faces there are in a respective player's possession and if there are more than five faces in a single suit present. 

It also builds an occurence map of how many times a face shows up in the 7 cards.

#### Signals For Stage 1:
- `deck_t deck_s1` (register the inputted deck as we'll be using it later and it may change if another player enters the pipeline)
- `logic[12:0] rank_mask` (bitmask for unique faces)
- `logic[12:0][2:0] rank_count` (occurence map for how many times a face shows up)
- `logic[3:0] suit_count` (bitmask for if there are more than five faces in a single suit present)

### Stage 2: Compute low computation ranks/categories plus their bitmasks
In stage 2, the module computes if high card, pair, trips, straight, flush, and/or quads are present in the 7 cards; stores found categories in a bitmask.

Once a category is detected, the module will build masks for that respective category (except for high card)

**Note: All of these happen in parallel so if the module finds, for example, both a trip and a pair in the 7, it will flag both and compute both of their masks.**

#### Signals For Stage 2:
- `logic[12:0] rank_mask_s2` (register the previously computed rank_mask as to not lose this information (we will be using it in later stages) if another player enters the pipeline)
- `logic[9:0] category_mask` (bitmask for categories/ranks found in the 7)
- `logic[12:0] pair_mask` (bitmask for marking if a pair exists in the 7 and of what face)
- `logic[12:0] trip_mask` (bitmask for marking if a trip exists in the 7 and of what face)
- `logic[12:0] straight_mask` (bitmask for marking if a straight exists in the 7, specifically, marking the highest card in the straight)
- `logic[12:0] flush_13` (bitmask from the suit that has a flush, if there is one; why I named it flush_13 I could not tell you, perhaps its because it operates a little differently from the other bitmasks?)
- `logic[12:0] quad_mask` (bitmask for marking if a quad exists in the 7 and of what face)

### Stage 3: Compute the remaining ranks/categories plus their bitmasks
In stage 3, the module builds off of the masks built in stage 2 (see above) to compute if two pair, full house, straight flush, and/or royal flush are present in the 7 cards; also stores found categories in a bitmask.

Once a category is detected, the module will do as it did in the previous stage and build masks for that respective category BUT ONLY FOR STRAIGHT FLUSH IN THIS STAGE. It is not conveinient to store them right now and I believe it would be better to just compute the hand later. Adding it inside the if-statement in this stage would unneccesarily deepen the logic level.

**Note: Same note from Stage 2 applies here.**

#### Signals For Stage 3:
- `logic [9:0] category_mask_s3` (All of the signals from here down to the `rank_mask_s3` are pipeline registers to ensure no loss of data (we will need to use these values later) if another player enters the pipeline)
- `logic [12:0] pair_mask_s3`
- `logic [12:0] trip_mask_s3`
- `logic [12:0] straight_mask_s3`
- `logic [12:0] flush_13_s3`
- `logic [12:0] quad_mask_s3`
- `logic [12:0] rank_mask_s3`
- `logic [12:0] straight_flush_mask` (bitmask for marking if a straight flush exists in the 7, specifically, marking the highest card in the straight flush)

### Stage 4: Compute best five in parallel for every category

In stage 4, the module, in parallel, computes every best hand as if it had every category.

This means alongside finding the hand that makes the player, for example, have a two pair (like holding pocket aces), the module also computes the best kickers the player with pocket aces has for the best possible hand of 5.

It does all of this by using local signals denoted with `_found` and each categories respective/associated bitmasks to compute these best five.

Found flags are specifcally used for when a best five needs more than one specific pieces (needing to swap indexes for storing both pairs of two pair) of card data to make it of that rank and for all kickers.

#### Signals For Stage 4:
- `logic [9:0] category_mask_s4` (Pipeline register for category mask as it'll be used in the last stage(stage 5))
- `logic [4:0][3:0] high_five` (All signal from here and on are for holding the best five for each respective category)
- `logic [4:0][3:0] pair_five`
- `logic [4:0][3:0] two_pair_five`
- `logic [4:0][3:0] trip_five`
- `logic [4:0][3:0] straight_five`
- `logic [4:0][3:0] flush_five`
- `logic [4:0][3:0] full_house_five`
- `logic [4:0][3:0] quad_five`
- `logic [4:0][3:0] straight_flush_five`
- `logic [4:0][3:0] royal_flush_five`

### Stage 5: Register the best rank and best five based on the actual best category
In stage 5, using a priority encoder, the module decides what is the highest hot bit in the category mask, this indicates the actual highest category of the 5 out of 7 best cards and then registers the best hand accordingly.

Will also register the respective rank based on the highest hot category.