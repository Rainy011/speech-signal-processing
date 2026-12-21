function m = compute_metrics(s, y, fs, winLen, hop, nfft)
% 语音增强客观指标：输出信噪比、分段信噪比与对数谱失真
% s 为纯净参考语音，y 为增强语音（等长）
s = s(:);
y = y(:);

% 输出信噪比
m.snr = 10*log10(sum(s.^2) / (sum((s-y).^2) + 1e-12));

% 分段信噪比：0.5 s 一段，仅统计语音能量较大的段，并限幅到 [-10, 35] dB
segLen = round(0.5*fs);
nSeg = floor(length(s)/segLen);
en = zeros(nSeg,1);
segSNR = zeros(nSeg,1);
for i = 1:nSeg
    idx = (i-1)*segLen + (1:segLen);
    en(i) = sum(s(idx).^2);
    segSNR(i) = 10*log10(sum(s(idx).^2) / (sum((s(idx)-y(idx)).^2) + 1e-12));
end
keep = en > 0.01*max(en);
m.ssnr = mean(max(min(segSNR(keep), 35), -10));

% 对数谱失真：只统计语音活动帧
w = hamming_win(winLen);
Ms = stft_mag(s, fs, winLen, hop, nfft, w);
My = stft_mag(y, fs, winLen, hop, nfft, w);
E = sum(Ms.^2, 1);
active = E > 0.02*max(E);
D = 20*log10((Ms(:,active) + 1e-12) ./ (My(:,active) + 1e-12));
m.lsd = mean(sqrt(mean(D.^2, 1)));
end
