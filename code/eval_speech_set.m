function S = eval_speech_set(cleanCell, fs, snr_db, opt, seeds)
% 在多条语音、多个噪声样本上重复实验，返回各指标的均值与标准差
nC = numel(cleanCell);
nS = numel(seeds);
N = nC*nS;
snr = zeros(N,1); delta = zeros(N,1); ssnr = zeros(N,1);
lsd = zeros(N,1); snr_in = zeros(N,1);
k = 0;
for i = 1:nC
    for j = 1:nS
        k = k + 1;
        m = eval_one(cleanCell{i}, fs, snr_db, 1000*i + seeds(j), opt);
        snr(k) = m.snr; delta(k) = m.delta; ssnr(k) = m.ssnr;
        lsd(k) = m.lsd; snr_in(k) = m.snr_in;
    end
end
S.snr = mean(snr); S.snr_std = std(snr);
S.delta = mean(delta); S.delta_std = std(delta);
S.ssnr = mean(ssnr); S.ssnr_std = std(ssnr);
S.lsd = mean(lsd); S.lsd_std = std(lsd);
S.snr_in = mean(snr_in);
end
