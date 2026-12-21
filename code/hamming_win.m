function w = hamming_win(L)
% 汉明窗（自行生成，不调用工具箱窗函数）
w = 0.54 - 0.46*cos(2*pi*(0:L-1)'/(L-1));
end
