module yappy_vga(CLOCK_50, KEY, LEDR, VGA_R, VGA_G, VGA_B,
                VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK, 
					 AUD_ADCDAT,AUD_BCLK, AUD_DACLRCK,
					 AUD_ADCLRCK,FPGA_I2C_SDAT,AUD_XCK,AUD_DACDAT,FPGA_I2C_SCLK,
					 SW, HEX5, HEX4, HEX1, HEX0);
			
															

    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = 8;
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = 7;
	 
	 parameter n_FPS = 26;
	 parameter FRAME_COUNT = 26'd1_666_666;

	 input wire CLOCK_50;	
	 input wire [3:0] KEY;
	 input		[3:0]	SW;
	 input AUD_ADCDAT;
	 
	 // Bidirectionals
	 inout				AUD_BCLK;
	 inout				AUD_ADCLRCK;
	 inout				AUD_DACLRCK;
 	 inout				FPGA_I2C_SDAT;
		 
	  // Outputs
	 output				AUD_XCK;
	 output				AUD_DACDAT;
	 output				FPGA_I2C_SCLK;
	 output wire [0:0] LEDR;
    output [7:0] VGA_R;
    output [7:0] VGA_G;
    output [7:0] VGA_B;
    output VGA_HS;
    output VGA_VS;
    output VGA_BLANK_N;
    output VGA_SYNC_N;
    output VGA_CLK;
	 output [6:0] HEX0, HEX1, HEX4, HEX5;

	 // The four signals below are used in demos that actively draw pixels on top of the 
    // background MIF
	 // these are placeholders that are fed into vga adapter
	 wire [8:0] colour;       
    wire [nX-1:0] X;         
    wire [nY-1:0] Y;         
    wire write; 
	 
	 
	 wire [8:0] appa_colour;       
    wire [nX-1:0] appa_X;         
    wire [nY-1:0] appa_Y;         
    wire appa_write; 

	 wire [8:0] fire1_colour;       
    wire [nX-1:0] fire1_X;         
    wire [nY-1:0] fire1_Y;         
    wire fire1_write;
	 wire [9:0] fire1_corner;
	 
	 wire [8:0] fire2_colour;       
    wire [nX-1:0] fire2_X;         
    wire [nY-1:0] fire2_Y;         
    wire fire2_write; 
	 wire [9:0] fire2_corner;
	 
	 wire [8:0] fire3_colour;       
    wire [nX-1:0] fire3_X;         
    wire [nY-1:0] fire3_Y;         
    wire fire3_write; 
	 wire [9:0] fire3_corner;

	 
	 wire [n_FPS:0] Qout; 
	 wire fps_en;
	 wire [6:0] next_y;
	 wire game_over;
	 wire flap;
	 wire done_appa, done_fire1, done_fire2, done_fire3;
	 wire hit1, hit2, hit3;
	 wire collision = hit1 | hit2 | hit3;
	 wire pass1 = (fire1_corner + 12 == 30); // when fire == appa's x (my shortcut way since the fires move by 1 pixel)
	 wire pass2 = (fire2_corner + 12 == 30);
	 wire pass3 = (fire3_corner + 12 == 30);
	 wire passed = pass1 | pass2 | pass3;
	 wire [7:0] score;
	 wire [7:0] high_score;
	 
	 FPS_counter #(.n(n_FPS), .FRAME_COUNT(FRAME_COUNT)) fps_counter (CLOCK_50, KEY[0], Qout, fps_en);
	 update_system update_physics (CLOCK_50, KEY[0], fps_en, flap, collision, next_y, game_over);
	 

	 animate_appa APPA (
        .clk(CLOCK_50),
        .resetn(KEY[0]),
		  .done_fire3(done_fire3), // after fire 3 
        .x0(8'd30),
        .new_y(next_y),
		  .game_over(game_over),
        .x(appa_X),
        .y(appa_Y),
        .colour(appa_colour),
        .write(appa_write)
		  );
		  
	 animate_fire1 fire1 (
			CLOCK_50, 
			KEY[0], 
			fps_en, // draw fire 1 first, then the rest of the sprites are layered on the screen
			1'd1, 
			game_over, 
			appa_Y,
			fire1_X, 
			fire1_Y, 
			fire1_colour, 
			fire1_write,
			done_fire1,
			hit1,
			fire1_corner);
			
		 animate_fire2 fire2 (
			CLOCK_50, 
			KEY[0], 
			done_fire1, 
			1'd1, 
			game_over, 
			appa_Y,
			fire2_X, 
			fire2_Y, 
			fire2_colour, 
			fire2_write,
			done_fire2,
			hit2,
			fire2_corner);
		
		 animate_fire3 fire3 (
			CLOCK_50, 
			KEY[0], 
			done_fire2, 
			1'd1, 
			game_over, 
			appa_Y,
			fire3_X, 
			fire3_Y, 
			fire3_colour, 
			fire3_write,
			done_fire3,
			hit3,
			fire3_corner);
			
		 
		 score_counter game_score (CLOCK_50, KEY[0], passed, score, high_score);
		 seg7 d0 (score[3], score[2], score[1], score[0], HEX0);
		 seg7 d1 (score[7], score[6], score[5], score[4], HEX1);
		 seg7 d4 (high_score[3], high_score[2], high_score[1], high_score[0], HEX4);
		 seg7 d5 (high_score[7], high_score[6], high_score[5], high_score[4], HEX5);
	
	

			
	// mux to select which sprite goes into vga at a time 
	assign X      = appa_write  ? appa_X  : 
                fire1_write ? fire1_X :
                fire2_write ? fire2_X : fire3_X;
					 
	assign Y      = appa_write  ? appa_Y  :
                fire1_write ? fire1_Y :
                fire2_write ? fire2_Y : fire3_Y;
					 
	assign colour = appa_write  ? appa_colour  :
                fire1_write ? fire1_colour :
                fire2_write ? fire2_colour : fire3_colour;
					 
  assign write  = appa_write | fire1_write | fire2_write | fire3_write;
	

	
    // instantiate the VGA adapter
    vga_adapter VGA (
        .resetn(KEY[0]),
        .clock(CLOCK_50),
        .color(colour),
        .x(X),
        .y(Y),
        .write(write),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK));
	
	// parameters from the vga adapter 
	defparam VGA.RESOLUTION = "160x120";
	defparam VGA.COLOR_DEPTH = 9;
	defparam VGA.BACKGROUND_IMAGE = "./sky2.mif";
	
	
	audio_demo voice (
		// Inputs
		CLOCK_50,
		KEY,

		AUD_ADCDAT,

		// Bidirectionals
		AUD_BCLK,
		AUD_ADCLRCK,
		AUD_DACLRCK,

		FPGA_I2C_SDAT,

		// Outputs
		AUD_XCK,
		AUD_DACDAT,

		FPGA_I2C_SCLK,
		SW,
		LEDR,
		flap);	
	


endmodule

module animate_appa (clk, resetn, done_fire3, x0, new_y, game_over, x, y, colour, write);
    input  clk, resetn;
    input  done_fire3;                   
    input  [7:0] x0;
    input  [6:0] new_y;              // y from update_system
    input  game_over;               // from update_system: 1 = Appa hit top/bottom
    output reg [7:0] x;
    output reg [6:0] y;
    output [8:0] colour;
    output write;

    (* ram_init_file = "appa.mif" *) reg [8:0] appa [0:511];
    (* ram_init_file = "sky2.mif" *)  reg [8:0] sky [0:19199];

    // ---------------- the 4 states ----------------
    parameter WAIT      = 2'd0,      // Appa on screen, wait for the enable
              ERASE     = 2'd1,      // paint sky over Appa at old_y
              DRAW      = 2'd2,      // paint Appa at draw_y
              GAME_OVER = 2'd3;      // Appa frozen at the bottom, do nothing until KEY0

    reg [1:0] state = DRAW;          // initial: draw Appa once
    reg [4:0] col = 0, row = 0;      // pixel inside the 32 x 16 box
    reg [6:0] old_y  = 7'd30;        // where Appa IS on screen
    reg [6:0] draw_y = 7'd30;        // where Appa is GOING
    reg [8:0] appa_c, sky_c;
    reg paint = 0, erasing = 0;

    wire last_pixel = (col == 31) && (row == 15); // keep track of appa's last pixel 
    wire [6:0] cur_y = (state == ERASE) ? old_y + row : draw_y + row; // current y pixel 

    // ---------------- memory reads + outputs ----------------
    always @(posedge clk) begin
        appa_c  <= appa[row*32 + col];
        sky_c   <= sky[cur_y*160 + x0 + col];
        x       <= x0 + col;
        y       <= cur_y;
        paint   <= (state == ERASE || state == DRAW) & resetn;
        erasing <= (state == ERASE);
    end

    // ---------------- fsm for animating  ----------------
    always @(posedge clk) begin
        if (!resetn) begin
            state  <= ERASE;         // KEY0: erase wherever Appa was (old_y kept) 
            draw_y <= 7'd30;         // draw him back at 30
				col <= 0; 
				row <= 0;
        end
        else begin
            case (state)

            WAIT: begin
                if (done_fire3) begin
                    draw_y <= new_y;                 // snapshot gravity's y
                    state  <= ERASE;
                end
                else  
						state <= WAIT;
					
					 
            end

            ERASE: begin
                if (last_pixel) begin  // stop erasing when last pixel is erased
                    col <= 0; row <= 0;
                    state <= DRAW;
						  
                end
                else begin
                    if (col == 31) begin col <= 0; row <= row + 1; end
                    else col <= col + 1;
                    state <= ERASE;
                end
            end

            DRAW: begin
                if (last_pixel) begin
                    col <= 0; row <= 0;
                    old_y <= draw_y;                 // remember where Appa is now
                    // game over 
                    if (game_over) state <= GAME_OVER;
                    else                               state <= WAIT;
                end
                else begin
                    if (col == 31) begin col <= 0; row <= row + 1; end
                    else col <= col + 1;
                    state <= DRAW;
                end
            end

            GAME_OVER: 
					state <= GAME_OVER;           // stay until KEY0
				
				default: state <= WAIT;
            endcase
        end
    end

    // erasing -> sky colour (always write); drawing -> Appa colour (skip magenta)
    assign colour = erasing ? sky_c : appa_c;
    assign write  = paint & (erasing | (appa_c != 9'b111_000_111));
endmodule





module animate_fire1 (clk, resetn, fps_en, y0, game_over, appa_y, x, y, colour, write, done_fire1, hit, fire1_corner);
    input  clk, resetn;
    input  fps_en;                   // 30 Hz enable
    input  [7:0] y0;
    input  game_over;               // from update_system: 1 = Appa hit top/bottom
	 input [6:0] appa_y;
    output reg [7:0] x;
    output reg [6:0] y;
    output [8:0] colour;
    output write;
	 output reg done_fire1;
	 output hit;
	 output reg [9:0] fire1_corner;
	 

    (* ram_init_file = "fire1.mif" *) reg [8:0] fire [0:1439];
    (* ram_init_file = "sky2.mif" *)  reg [8:0] sky [0:19199];

    // ---------------- the 4 states ----------------
    parameter WAIT      = 2'd0,      
              ERASE     = 2'd1,     
              DRAW      = 2'd2,      
              GAME_OVER = 2'd3;      

    reg [1:0] state = WAIT;
	 reg [4:0] col = 0;
    reg [6:0] row = 0;     
	 
    reg [9:0] old_x  = 10'sd160;        
    reg [9:0] draw_x = 10'sd160;        
    reg [8:0] fire_c, sky_c;
    reg paint = 0, erasing = 0;
	 reg reset_flag = 1;

	 // each pillar is 12 x 160 pixels
    wire last_pixel = (col == 11) && (row == 119);
    wire signed [9:0] cur_x = (state == ERASE) ? old_x + col : draw_x + col; 

    // ---------------- memory reads + outputs ----------------
    always @(posedge clk) begin
        fire_c  <= fire[row*12 + col];
        sky_c   <= sky[row*160 + cur_x];
        x       <= cur_x; // coordinate of pixel on screen (sent to vga)
        y       <= row;  // coordinate of pixel on screen (sent to vga)
        paint   <= (state == ERASE || state == DRAW) & resetn & (cur_x >= 0 && cur_x < 160);
        erasing <= (state == ERASE);
		  fire1_corner <= draw_x;
    end

    // ---------------- fsm for animating  ----------------
	 
    always @(posedge clk) begin
        if (!resetn) begin
            state  <= WAIT;         
            draw_x <= 10'sd160;   
			   reset_flag <= 1;	
				col <= 0; 
				row <= 0;
				done_fire1 <= 0;
        end
        else begin
			   done_fire1 <= 0;
				
            case (state)

            WAIT: begin
                if (fps_en) begin               
                    state  <= ERASE;
						  if (reset_flag) begin                // first turn after reset
                        draw_x   <= 160;               // back to start (off screen right)
                        reset_flag <= 0;
						  end 
						  else if (old_x == -5'sd12)
								draw_x <= 9'sd158;
						  else 
						      draw_x <= old_x - 1;
						  
                end
                else 
						state <= WAIT;
						
					
            end

            ERASE: begin // erases the old_x
                if (last_pixel) begin
                    col <= 0; row <= 0;
                    state <= DRAW;
						  
                end
                else begin
                    if (col == 11) begin 
						col <= 0; 
						row <= row + 1; 
					end
                    else col <= col + 1;
                    state <= ERASE;
                end
            end

            DRAW: begin // draws draw_x
                if (last_pixel) begin
                    col <= 0; 
					row <= 0;
                    old_x <= draw_x;  
					done_fire1 <= 1;
                    if (game_over) 
						state <= GAME_OVER;
                    else 
						state <= WAIT;
                end
                else begin
                    if (col == 11) begin 
						col <= 0; 
						row <= row + 1; 
					end
                    else col <= col + 1;
                    
					state <= DRAW;
						  
                end
            end

            GAME_OVER: 
					state <= GAME_OVER;           // stay until KEY0
				
				default: state <= WAIT;
            endcase
        end
    end

    
    assign colour = erasing ? sky_c : fire_c;
    assign write  = paint & (erasing | (fire_c != 9'b111_000_111)); 
	 
	 // detects if appa and fire overlap at any pixel
	 //  conditions: if we are in draw state and outside the hardcoded gap  
	 // and is overlapping with appa's current coordinates, then it's a hit 
	 assign hit =  (state == DRAW) && ((y < 7'd38) || (y >= 7'd81))
                  && (x >= 8'd34) && (x < 8'd59) // shrink hit box slightly 
                  && (y >= appa_y + 1) && (y < appa_y + 15); // if appa's y overlaps with the top and bottom fire respectively

endmodule
 



module animate_fire2 (clk, resetn, done_fire1, y0, game_over, appa_y, x, y, colour, write, done_fire2, hit, fire2_corner);
    input  clk, resetn;
    input  done_fire1;                   
    input  [7:0] y0;
    input  game_over;               // from update_system: 1 = Appa hit top/bottom
	 input [6:0] appa_y;
    output reg [7:0] x;
    output reg [6:0] y;
    output [8:0] colour;
    output write;
	 output reg done_fire2;
	 output hit;
	 output reg [9:0] fire2_corner;
	 

    (* ram_init_file = "fire2.mif" *) reg [8:0] fire [0:1439];
    (* ram_init_file = "sky2.mif" *)  reg [8:0] sky [0:19199];

    // ---------------- the 4 states ----------------
    parameter WAIT      = 2'd0,      
              ERASE     = 2'd1,     
              DRAW      = 2'd2,      
              GAME_OVER = 2'd3;      

    reg [1:0] state = WAIT;
	 reg [4:0] col = 0;
    reg [6:0] row = 0;     
	 
    reg [9:0] old_x  = 10'sd217;        
    reg [9:0] draw_x = 10'sd217;        
    reg [8:0] fire_c, sky_c;
    reg paint = 0, erasing = 0;
	 reg reset_flag = 1;

	 // each pillar is 12 x 160 pixels
    wire last_pixel = (col == 11) && (row == 119);
    wire signed [9:0] cur_x = (state == ERASE) ? old_x + col : draw_x + col; // sends this to vga adapter

    // ---------------- memory reads + outputs ----------------
    always @(posedge clk) begin
        fire_c  <= fire[row*12 + col];
        sky_c   <= sky[row*160 + cur_x];
        x       <= cur_x;
        y       <= row;
        paint   <= (state == ERASE || state == DRAW) & resetn & (cur_x >= 0 && cur_x < 160);
        erasing <= (state == ERASE);
		  fire2_corner <= draw_x;
    end

    // ---------------- fsm for animating  ----------------
	 
    always @(posedge clk) begin
        if (!resetn) begin
            state  <= WAIT;         
            draw_x <= 10'sd217;   
			reset_flag <= 1;	
			col <= 0; 
			row <= 0;
			done_fire2 <= 0;
        end
        else begin
			   done_fire2 <= 0;
				
            case (state)

            WAIT: begin
                if (done_fire1) begin               
                    state  <= ERASE;
						if (reset_flag) begin                // first turn after reset
                        draw_x   <= 217;               // back to start (off screen right)
                        reset_flag <= 0;
						  end 
						  else if (old_x == -5'sd12)
								draw_x <= 9'sd158;
						  else 
						      draw_x <= old_x - 1;
						  
                end
                else 
						state <= WAIT;
						
					
            end

            ERASE: begin // erases the old_x
                if (last_pixel) begin
                    col <= 0; row <= 0;
                    state <= DRAW;
						  
                end
                else begin
                    if (col == 11) begin 
						col <= 0; 
						row <= row + 1; 
					end
                    else col <= col + 1;
                    state <= ERASE;
                end
            end

            DRAW: begin // draws draw_x
                if (last_pixel) begin
                    col <= 0; 
					row <= 0;
                    old_x <= draw_x;  
					done_fire2 <= 1;
                    if (game_over) 
						state <= GAME_OVER;
                    else 
						state <= WAIT;
                end
                else begin
                    if (col == 11) begin 
						col <= 0; 
						row <= row + 1; 
					end
                    else col <= col + 1;
                    state <= DRAW;
						  
                end
            end

            GAME_OVER: 
					state <= GAME_OVER;           // stay until KEY0
				
				default: state <= WAIT;
            endcase
        end
    end

    
    assign colour = erasing ? sky_c : fire_c;
    assign write  = paint & (erasing | (fire_c != 9'b111_000_111)); 
	 
	  // detects if appa and fire overlap at any pixel
	 //  conditions: if we are in draw state and outside the hardcoded gap  
	 // and is overlapping with appa's current coordinates, then it's a hit 
	 assign hit =  (state == DRAW) && ((y < 7'd25) || (y >= 7'd64))  // top fire length: 25, gap length: 39 
                  && (x >= 8'd34) && (x < 8'd59) // shrink hit box slightly 
                  && (y >= appa_y + 1) && (y < appa_y + 15); // if appa's y overlaps with the top and bottom fire respectively

endmodule



module animate_fire3 (clk, resetn, done_fire2, y0, game_over, appa_y, x, y, colour, write, done_fire3, hit, fire3_corner);
    input  clk, resetn;
    input  done_fire2;                   
    input  [7:0] y0;
    input  game_over;               // from update_system: 1 = Appa hit top/bottom
	 input [6:0] appa_y;
    output reg [7:0] x;
    output reg [6:0] y;
    output [8:0] colour;
    output write;
	 output reg done_fire3;
	 output hit;
	 output reg [9:0] fire3_corner;
	 

    (* ram_init_file = "fire3.mif" *) reg [8:0] fire [0:1439];
    (* ram_init_file = "sky2.mif" *)  reg [8:0] sky [0:19199];

    // ---------------- the 4 states ----------------
    parameter WAIT      = 2'd0,      
              ERASE     = 2'd1,     
              DRAW      = 2'd2,      
              GAME_OVER = 2'd3;      

    reg [1:0] state = WAIT;
	 reg [4:0] col = 0;
    reg [6:0] row = 0;     
	 
    reg [9:0] old_x  = 10'sd274;        
    reg [9:0] draw_x = 10'sd274;        
    reg [8:0] fire_c, sky_c;
    reg paint = 0, erasing = 0;
	 reg reset_flag = 1;

	 // each pillar is 12 x 160 pixels
    wire last_pixel = (col == 11) && (row == 119);
    wire signed [9:0] cur_x = (state == ERASE) ? old_x + col : draw_x + col; // sends this to vga adapter

    // ---------------- memory reads + outputs ----------------
    always @(posedge clk) begin
        fire_c  <= fire[row*12 + col];
        sky_c   <= sky[row*160 + cur_x];
        x       <= cur_x;
        y       <= row;
        paint   <= (state == ERASE || state == DRAW) & resetn & (cur_x >= 0 && cur_x < 160);
        erasing <= (state == ERASE);
		  fire3_corner <= draw_x;
    end

    // ---------------- fsm for animating  ----------------
	 
    always @(posedge clk) begin
        if (!resetn) begin
            state  <= WAIT;         
            draw_x <= 10'sd274;  
			reset_flag <= 1;	
			col <= 0; 
			row <= 0;
			done_fire3 <= 0;
        end
        else begin
			   done_fire3 <= 0;
				
            case (state)

            WAIT: begin
                if (done_fire2) begin               
                    state  <= ERASE;
						  if (reset_flag) begin                // first turn after reset
                        draw_x   <= 274;               // back to start (off screen right)
                        reset_flag <= 0;
						  end 
						  else if (old_x == -5'sd12)
								draw_x <= 9'sd158;
						  else 
						      draw_x <= old_x - 1;
						  
                end
                else 
						state <= WAIT;
						
					
            end

            ERASE: begin // erases the old_x
                if (last_pixel) begin
                    col <= 0; 
					row <= 0;
                    state <= DRAW;
						  
                end
                else begin
                    if (col == 11) begin 
						col <= 0; 
						row <= row + 1; 
					end
                    else col <= col + 1;
                    state <= ERASE;
                end
            end

            DRAW: begin // draws draw_x
                if (last_pixel) begin
                    col <= 0; row <= 0;
                    old_x <= draw_x;  
					done_fire3 <= 1;
                    if (game_over) 
						state <= GAME_OVER;
                    else                               
						state <= WAIT;
                end
                else begin
                    if (col == 11) begin 
						col <= 0; 
						row <= row + 1; 
					end
                    else col <= col + 1;
                    state <= DRAW;
						  
                end
            end

            GAME_OVER: 
					state <= GAME_OVER;           // stay until KEY0
				
				default: state <= WAIT;
            endcase
        end
    end

    
    assign colour = erasing ? sky_c : fire_c;
    assign write  = paint & (erasing | (fire_c != 9'b111_000_111)); 
	  // detects if appa and fire overlap at any pixel
	 // conditions: if we are in draw state and outside the hardcoded gap  
	 // and is overlapping with appa's current coordinates, then it's a hit 
	 assign hit = (state == DRAW) && ((y < 7'd56) || (y >= 7'd95))
                  && (x >= 8'd34) && (x < 8'd59) // shrink hit box slightly 
                  && (y >= appa_y + 1) && (y < appa_y + 15); // if appa's y overlaps with the top and bottom fire respectively
endmodule











// FPS counter
// we want to update the physics at a frequency of 30hz (standard) so 50 million / 30 = 1,666,666 
module FPS_counter (Clk_50, resetn, Q, E);
	parameter n = 26;
	input Clk_50, resetn;
	output reg [n-1:0] Q;
	output reg E;
	
	parameter FRAME_COUNT = 26'd1_666_666; // updates 30 fps
	
	always @ (posedge Clk_50) // synchronous 
		begin 
			if (!resetn) 
				begin
					Q <= FRAME_COUNT; // reset back to 25 million
					E <= 1'b0; // reset enable
				end	
			else if (Q == 0) // comparator
				begin
					E <= 1'b1; // enable is on
					Q <= FRAME_COUNT; // when counter reaches zero, wrap around 
				end
			else 
				begin 
					Q <= Q - 1'b1; // count down from the max number 50 million
					E <= 1'b0; // make sure enable is off otherwise 
				end
		end 
endmodule 



// updating display 
module update_system (Clk_50, resetn, fps_en, flap, collision, y, game_over);
	input Clk_50, resetn, fps_en, flap, collision; // E is for 1 sec timer, flap is the player input 
	output reg signed [7:0] y;
	output reg game_over; // flag
	
	reg signed [3:0] velocity;
	reg signed [7:0] next_y;
	
	
	
	always @(*) begin
        next_y = y + velocity;
    end

	
	always @(posedge Clk_50)
		begin 
			if (!resetn) begin
				y <= 8'd30; // reset to digit 6 if reset 
				velocity <= -4'sd2; 
				game_over <= 0;
				
				
			end
			
			else 
				begin 
				
				if (collision) 
					game_over <= 4'b1;   // fire collision = game over
					
				
				if (flap) // flap
					begin
						velocity <= -4'sd2; // if sound detected, give an upward velocity 
						
						
					end
				
				if (fps_en && !game_over) // fps_en will become our regular physics update enable 
					begin
						// updating y position 
						if (next_y >= 8'sd104)
							begin
							y <= 8'sd104; // stay at digit 119 - 15 (game over state)
							game_over <= 1'b1;
							end
						else if (next_y <= 8'sd0)
							begin 
							y <= 8'd0; // stay at digit 0 (game over state)
							game_over <= 1'b1;
							end
						else 
							y <= next_y[7:0];
						
						// gravity
						if (!flap) // when key1 not pressed
						begin 
							if (velocity < 4'sd1) // if velocity is less than or equal to terminal velocity
								velocity <= velocity + 1; // increase the velocity
								
						end
					end
				end
		end
endmodule 




module score_counter (Clk, resetn, passed, score, high_score);
	input Clk, resetn, passed;
	output reg [7:0] score;
	output reg [7:0] high_score = 0;
	reg passed_;
	
	always @(posedge Clk)
		begin
			if (!resetn) begin 
				score <= 0;
				passed_ <= 0;
			end
        else begin
            passed_ <= passed;

            if (passed && !passed_) begin
                score <= score + 1;
					 
					 if (score + 1 > high_score)
						high_score <= score + 1;
				end
        end
    end
endmodule


// 7 seg for hexadecimals
module seg7 (m3, m2, m1, m0, hex);
	input m0, m1, m2, m3;
	output [6:0] hex; 
	
	// for hexadecimals 
	assign hex[0] = (~m1 & (~m3 & ~m2 & m0 | ~m3 & m2 & ~m0 | m3 & m2 & m0)) | (m3 & ~m2 & m1 & m0); 
	assign hex[1] = (m3&m2&~m1&~m0) | (~m3&m2&~m1&m0) | (m3&m1&m0) | (m2&m1&~m0);
	assign hex[2] = (~m3&~m2&m1&~m0) | (m3&m2&~m1&~m0) | (m3&m2&m1); 
	assign hex[3] = (~m3&m2&~m1&~m0) | (~m3&~m2&~m1&m0) | (m2&m1&m0) | (m3&~m2&m1&~m0);
	assign hex[4] = (~m3&m0) | (~m3&m2&~m1) | (m3&~m2&~m1&m0);
	assign hex[5] = (~m3&~m2&m0) | (~m3&m1&m0) | (~m3&~m2&m1) | (m3&m2&~m1&m0);
	assign hex[6] = (~m3&~m2&~m1) | (~m3&m2&m1&m0) | (m3&m2&~m1&~m0);
	
endmodule 
