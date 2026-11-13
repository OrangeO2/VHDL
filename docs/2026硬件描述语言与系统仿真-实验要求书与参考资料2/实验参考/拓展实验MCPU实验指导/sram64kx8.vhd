-- SRAM的行为模型

use std.textio.all;

Library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- 模块外部接口定义
entity sram64kx8 is
  generic (rom_data_file_name: string := "sram64kx8.dat");  -- 缺省的初始化数据文件名

  port (ncs1, cs2: in std_logic;                        -- 片选信号(ncs1是低电平有效，cs2是高电平有效) 
        addr     : in std_logic_vector( 15 downto 0 );  -- 地址总线
        data     : inout std_logic_vector( 7 downto 0 );-- 数据总线（双向）
        nwe      : in std_logic;                        -- 写使能（低电平有效）
        noe      : in std_logic;                        -- 读使能（低电平有效）
        reset    : in std_logic -- dummy
       );
end sram64kx8;

-- 模块（行为）结构定义
architecture sram_behaviour of sram64kx8 is
begin
                                                             
    mem: process
   
        constant low_address : natural := 0;            -- 地址最低值
        constant high_address: natural := 65535;        -- 地址最高值（64K SRAM）

        subtype byte is std_logic_vector( 7 downto 0 ); -- 每个存储单元存储8-bit数据

    type memory_array is                                -- 定义RAM的数据存储数组类型
        array (natural range low_address to high_address) of byte;

        variable mem: memory_array;                     -- 定义数据存储数组
        variable address : natural;                     -- 地址信号（natural是包括0的正整数）
        variable L : line;                              -- 用于文件读写的“字串”变量

    -- 加载数据文件（初始化内存数据内容）
    procedure load( mem: out memory_array) is
        --file binary_file : text is in rom_data_file_name;   -- 打开初始化用的数据文件（文本文件，VHDL'87语法）
        file binary_file : text open read_mode is rom_data_file_name;
        
        variable L : line;
        variable add, val, i : natural;
        variable c : character;
    begin
        -- 屏幕上打印提示信息
        write( output, "sram initialization:" );    
        
        -- 存储矩阵初始内容清零
        for add in low_address to high_address loop
            mem(add) := "00000000";
        end loop; 
        
        -- 从数据文件读取内容放入RAM存储矩阵
        while not endfile(binary_file) loop
            readline(binary_file, L );  -- 读取一行
            read (L, add);              -- 读取地址
            read (L, c );               -- 读取一个字符（空格，丢弃）
       
            -- 顺序读取8-bit数据中的每个bit对应的字符，并转换成二进制数
            -- 每读取一个bit，就将其插入二进制变量val的最右端
            -- （原先的数据bit左移一位，然后将读入的bit放置在val的最低位）
            val := 0; 
            for i in 0 to 7 loop
                val := val + val;       -- 相当于val左移一位 
                read (L, c );           -- 读取一个bit
                if c = '1' then         -- 根据读取的bit，确定val最低位值
                    val := val + 1;
                end if;
            end loop;
           
           -- 将读入的信息在屏幕上打印出来
           write( L, add);
           write( L, ' ' );
           write( L, val);
           writeline( output, L );
           
           -- 将读入的数据存放于数组内
           mem( add ) := std_logic_vector(to_unsigned(val,8));
        end loop;
    end load;

    begin
        -- 调用procedure，从数据文件加载数据到ram数组
        load( mem );
        
        -- 初始时刻数据总线处于高阻
        data <= "ZZZZZZZZ" ;
      

        -- 读写操作
        loop
            -- 等待片信号到来
            if (ncs1 = '0') and (cs2 = '1') then
                address := to_integer(unsigned(addr));    -- 获取地址，并转换成整数
            
            -- 读写操作（注意：写操作优先级高于读操作）
            if nwe = '0' then
                -- 处理写命令
                mem( address ) := data(7 downto 0);  -- 数据总线内容存入RAM内部数组
               data <= "ZZZZZZZZ";  -- 输出高阻（数据总线由外部驱动）
            elsif nwe = '1' then
                if noe = '0' then
                    -- 读操作
                  data <= mem( address );
               else 
                  data <= "ZZZZZZZZ";
               end if;
            else
               data <= "ZZZZZZZZ";
            end if;
         else
            -- 片选没有选中
            data <= "ZZZZZZZZ";
         end if;

         -- 等待外部管脚信号变化
         wait on ncs1, cs2, nwe, noe, addr, data;
      end loop;
   end process;
end sram_behaviour;


