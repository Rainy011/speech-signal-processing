function [m, y, x, sPad] = eval_one(clean, fs, snr_db, seed, opt)
% 单次仿真：加性白噪声、谱减增强、计算语音指标
clean = clean(:);
pad = round(opt.padSec*fs);
sPad = [zeros(pad,1); clean];

% 固定随机种子，使不同算法配置在同一含噪样本上比较
rng(seed, 'twister');
noise = randn(length(sPad), 1);
noise = noise * sqrt(sum(sPad.^2) / (sum(noise.^2) * 10^(snr_db/10)));
x = sPad + noise;
y = specsub_enhance(x, fs, opt);

m.snr_in = 10*log10(sum(sPad.^2) / sum((x - sPad).^2));
met = compute_metrics(sPad, y, fs, opt.winLen, opt.hop, opt.nfft);
m.snr = met.snr;
m.ssnr = met.ssnr;
m.lsd = met.lsd;
m.delta = m.snr - m.snr_in;
end
