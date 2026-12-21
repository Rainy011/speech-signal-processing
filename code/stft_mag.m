function [M, t, f] = stft_mag(x, fs, winLen, hop, nfft, win)
% 短时傅里叶变换幅度谱（各帧按列存放，供绘图与指标计算使用）
% 注：为便于边缘帧的完整分帧，内部在信号两端补零
x = x(:);
if nargin < 6 || isempty(win)
    win = hamming_win(winLen);
end
x = [zeros(winLen,1); x; zeros(winLen,1)];
nFrames = floor((length(x)-winLen)/hop) + 1;
K = nfft/2 + 1;
M = zeros(K, nFrames);
for m = 1:nFrames
    idx = (1:winLen) + (m-1)*hop;
    X = fft(x(idx).*win, nfft);
    M(:,m) = abs(X(1:K));
end
t = ((0:nFrames-1)*hop + winLen/2 - winLen) / fs;
f = (0:K-1)' * fs / nfft;
end
