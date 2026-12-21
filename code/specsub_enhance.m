function y = specsub_enhance(x, fs, opt)
% 谱减法语音增强（基本谱减法与改进谱减法的统一实现）
% 输入：
%   x   含噪语音（列向量）
%   fs  采样率
%   opt 参数结构体，字段包括：
%       winLen/hop/nfft  分帧参数
%       alpha            过减因子
%       beta             谱底限系数
%       smooth           帧间平滑因子 lambda（0 表示不平滑，0~1）
%       fullwave         是否采用全波整流（false 为半波整流）
%       noiseFrames      用于估计噪声幅度谱的帧数
% 输出：
%   y   增强语音（长度与输入相同）
x = x(:);
L = opt.winLen;
H = opt.hop;
Nfft = opt.nfft;
w = hamming_win(L);
K = Nfft/2 + 1;

% 两端补零，保证边缘帧完整并便于重叠相加
xp = [zeros(L,1); x; zeros(L+H,1)];
Np = length(xp);
nFrames = floor((Np-L)/H) + 1;

% 1) 噪声幅度谱估计：取前 noiseFrames 帧取平均
magN = zeros(K,1);
nf = min(opt.noiseFrames, nFrames);
for m = 1:nf
    idx = (1:L) + (m-1)*H;
    X = fft(xp(idx).*w, Nfft);
    magN = magN + abs(X(1:K));
end
magN = magN / nf;

% 2) 逐帧计算谱减增益（半波/全波整流 + 谱底限）
G = zeros(K, nFrames);
for m = 1:nFrames
    idx = (1:L) + (m-1)*H;
    X = fft(xp(idx).*w, Nfft);
    mag = abs(X(1:K));

    d = mag - opt.alpha*magN;
    if opt.fullwave
        sub = abs(d);             % 全波整流
    else
        sub = max(d, 0);          % 半波整流
    end
    magOut = max(sub, opt.beta*mag);   % 谱底限，抑制残余噪声起伏
    G(:,m) = min(magOut./(mag + 1e-12), 1);   % 增益限制在 [0,1]
end

% 3) 帧间三点平滑（非因果，离线处理）：G_s = (1-lam)G_m + lam/2*(G_{m-1}+G_{m+1})
if opt.smooth > 0
    lam = opt.smooth;
    Gs = G;
    Gs(:,2:end-1) = (1-lam)*G(:,2:end-1) + 0.5*lam*(G(:,1:end-2) + G(:,3:end));
    Gs(:,1) = (1-lam/2)*G(:,1) + 0.5*lam*G(:,2);
    Gs(:,end) = (1-lam/2)*G(:,end) + 0.5*lam*G(:,end-1);
    G = Gs;
end

% 4) 重叠相加合成
yPad = zeros(Np,1);
wSum = zeros(Np,1);
for m = 1:nFrames
    idx = (1:L) + (m-1)*H;
    X = fft(xp(idx).*w, Nfft);
    Gfull = [G(:,m); G(end-1:-1:2,m)];
    xhat = real(ifft(X.*Gfull));
    yPad(idx) = yPad(idx) + xhat(1:L).*w;
    wSum(idx) = wSum(idx) + w.^2;
end
wSum(wSum < 1e-8) = 1;
yPad = yPad ./ wSum;
y = yPad(L+1 : L+length(x));
end
