---------------------------------------------------------------------------------
-- composite_sync by Dar (darfpga@aol.fr)
-- http://darfpga.blogspot.fr
--
-- Generate composite sync and blank for tv mode from h/v syncs
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_unsigned.all;
use IEEE.numeric_std.all;

entity video_sync is
port(
	clk32 : in std_logic;
	pause : in std_logic;
	-- Centrado CRT: desplazamiento del sincronismo de salida.
	-- hoff en dots (-24..+24, pasos de 2), voff en líneas (-16..+16).
	hoff  : in signed(5 downto 0);
	voff  : in signed(5 downto 0);
	hsync : in std_logic;
	vsync : in std_logic;
	ntsc  : in std_logic;
	wide  : in std_logic;
	hsync_out : out std_logic;
	vsync_out : out std_logic;
	hblank : out std_logic;
	vblank : out std_logic
);
end;

architecture struct of video_sync is

	-- Suma un offset a un umbral con wrap módulo el total (dots por
	-- línea o líneas por frame). El offset máximo es 24, así que una
	-- sola corrección basta para volver al rango 0..total-1.
	function wrap(umbral : integer; offset : integer; total : integer)
		return integer is
		variable r : integer;
	begin
		r := umbral + offset;
		if r >= total then
			r := r - total;
		elsif r < 0 then
			r := r + total;
		end if;
		return r;
	end function;

	signal clk_cnt : std_logic_vector(1 downto 0);
	signal vsync_r : std_logic;
	signal hsync_r : std_logic;
	signal hsync_r0 : std_logic;

begin

process(clk32)
	variable  dot_count : integer range 0 to 1023 := 0;
	-- Offsets de centrado latcheados: solo cambian al empezar un frame
	-- nuevo, para que ajustar desde el OSD no desincronice la imagen
	-- a mitad de frame.
	variable  hoff_r : integer range -32 to 31 := 0;
	variable  voff_r : integer range -32 to 31 := 0;
	variable line_count : integer range 0 to 511 := 0;
	variable line_reset : std_logic := '0';
	begin
	if falling_edge(clk32) then
		hsync_r0 <= hsync;
		if hsync_r0 = '0' and hsync = '1' then
			clk_cnt <= "11";
		else
			clk_cnt <= clk_cnt + '1';
		end if;
	end if;

	if rising_edge(clk32) then
		if clk_cnt = "00" and pause = '0' then
			vsync_r <= vsync;
			hsync_r <= hsync;

			if hsync_r = '0' and hsync = '1' then
				dot_count := 0;
				if line_reset = '1' then
					line_count := 0;
					line_reset := '0';
				else
					line_count := line_count + 1;
				end if;
			else
				dot_count := dot_count + 1;
			end if;

			if vsync_r = '0' and vsync = '1' then
				line_reset := '1';
				-- Nuevo frame: se toman los offsets del OSD.
				hoff_r := to_integer(hoff);
				voff_r := to_integer(voff);
			end if;
			
			if ntsc = '1' then
				-- NTSC (520 dots/línea, 263 líneas): umbrales + offset.
				if dot_count     = wrap(054, hoff_r, 520) then hsync_out <= '0'; end if;
				if dot_count     = wrap(016, hoff_r, 520) then hsync_out <= '1';
					if line_count = wrap(000, voff_r, 263) then vsync_out <= '1'; end if;
					if line_count = wrap(004, voff_r, 263) then vsync_out <= '0'; end if;
				end if;

				if line_count = wrap(000, voff_r, 263) then vblank <= '1'; end if;
				if line_count = wrap(013, voff_r, 263) then vblank <= '0'; end if;

				if wide = '0' then
					if dot_count  = 516 then hblank <= '1'; end if;
					if dot_count  = 112 then hblank <= '0'; end if;
				else
					if dot_count  = 496 then hblank <= '1'; end if;
					if dot_count  = 132 then hblank <= '0'; end if;
				end if;
			else
				-- PAL (504 dots/línea, 312 líneas): umbrales + offset.
				if dot_count     = wrap(048, hoff_r, 504) then hsync_out <= '0'; end if;
				if dot_count     = wrap(010, hoff_r, 504) then hsync_out <= '1';
					if line_count = wrap(307, voff_r, 312) then vsync_out <= '1'; end if;
					if line_count = wrap(311, voff_r, 312) then vsync_out <= '0'; end if;
				end if;

				if line_count = wrap(298, voff_r, 312) then vblank <= '1'; end if;
				if line_count = wrap(028, voff_r, 312) then vblank <= '0'; end if;

				if wide = '0' then
					if dot_count  = 489 then hblank <= '1'; end if;
					if dot_count  = 107 then hblank <= '0'; end if;
				else
					if dot_count  = 463 then hblank <= '1'; end if;
					if dot_count  = 133 then hblank <= '0'; end if;
				end if;
			end if;

		end if;
	end if;
end process;

end architecture;