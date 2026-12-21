function N = eval_noise_set(fs, opt, seeds, durSec)
% 纯噪声输入下的残余噪声指标（用于评价音乐噪声强弱）
if nargin < 4
    durSec = 4;
end
nSkip = round(0.2*fs/opt.hop);
sfm = zeros(numel(seeds),1);
sk = zeros(numel(seeds),1);
rmsv = zeros(numel(seeds),1);
for j = 1:numel(seeds)
    rng(7000 + seeds(j), 'twister');
    n = randn(round(durSec*fs), 1);
    y = specsub_enhance(n, fs, opt);
    [a, b, ~, r] = noise_metrics(y, fs, opt.winLen, opt.hop, opt.nfft, nSkip);
    sfm(j) = a;
    sk(j) = b;
    rmsv(j) = r;
end
N.sfm = mean(sfm); N.sfm_std = std(sfm);
N.sk = mean(sk); N.sk_std = std(sk);
N.rms = mean(rmsv); N.rms_std = std(rmsv);
end
