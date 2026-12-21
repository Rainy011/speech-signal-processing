function [sfm, sk, meanSpec, rmsVal] = noise_metrics(y, fs, winLen, hop, nfft, nSkip)
% 残余噪声（音乐噪声）统计指标：
%   sfm      平均谱平坦度（几何均值/算术均值），越小说明谱峰越突出
%   sk       平均谱峰度（功率谱沿时间轴的峰度），越大说明噪声越呈孤立尖峰
%   meanSpec 平均功率谱
%   rmsVal   去除起始段后的残余噪声均方根值
M = stft_mag(y, fs, winLen, hop, nfft);
M = M(:, nSkip+1:end);
P = M.^2 + 1e-12;

% 谱平坦度（逐帧计算后取平均）
sfm = mean(exp(mean(log(P), 1)) ./ mean(P, 1));

% 谱峰度：仅统计有残余能量的频点
mu = mean(P, 2);
sd = std(P, 0, 2);
act = (sd > 1e-7*max(sd)) & (mu > 1e-5*max(mu));
if nnz(act) < 3
    sk = 0;
else
    skv = mean(((P(act,:) - mu(act)).^4) ./ (sd(act).^4 + 1e-12), 2);
    sk = mean(skv);
end
meanSpec = mean(P, 2);

% 残余噪声均方根值（跳过用于噪声估计的起始段）
startIdx = min(nSkip*hop + 1, length(y));
rmsVal = sqrt(mean(y(startIdx:end).^2));
end
