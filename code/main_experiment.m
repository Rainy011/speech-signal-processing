% main_experiment.m
% 谱减法语音增强仿真：基准对比、参数扫描、信噪比扫描与音乐噪声分析
% 运行前 data 目录下需有 speech1~3.wav（16 kHz/16 bit 单声道）
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'code'));
dataDir = fullfile(root,'data');
resDir  = fullfile(root,'results');
if ~exist(resDir,'dir'), mkdir(resDir); end
rng(0,'twister');

%% 1. 统一参数设置
P = struct();
P.fs = 16000;              % 采样率 / Hz
P.winLen = 400;            % 帧长 25 ms
P.hop = 160;               % 帧移 10 ms
P.nfft = 512;              % FFT 点数
P.padSec = 0.30;           % 前导静音时长 / s（提供噪声估计段）
P.noiseFrames = 15;        % 噪声估计帧数（0.15 s）
P.snr0 = 5;                % 基准输入信噪比 / dB
P.seeds = 1:5;             % 每条语音的噪声样本数
P.snrList = [0 5 10 15];
P.alphaList = [1.0 1.5 2.0 2.5 3.0 3.5 4.0];
P.betaList = [0 0.001 0.003 0.01 0.03 0.05 0.10];
P.lamList = [0 0.2 0.4 0.6 0.8];

makeOpt = @(alpha,beta,lam,fullwave) struct('winLen',P.winLen,'hop',P.hop, ...
    'nfft',P.nfft,'alpha',alpha,'beta',beta,'smooth',lam, ...
    'fullwave',fullwave,'noiseFrames',P.noiseFrames,'padSec',P.padSec);

%% 2. 读入测试语音
files = {'speech1.wav','speech2.wav','speech3.wav'};
clean = cell(numel(files),1);
for i = 1:numel(files)
    [x, fsIn] = audioread(fullfile(dataDir, files{i}));
    if fsIn ~= P.fs
        error('语音 %s 的采样率不是 16 kHz', files{i});
    end
    clean{i} = mean(x, 2);
end

%% 3. 基准对比与消融实验（输入 SNR = 5 dB）
cfgName = {'含噪语音（未处理）','基本谱减','仅加过减因子','再加谱底限','再加帧间平滑','改进谱减（全波整流）'};
cfgOpt = {makeOpt(0, 0, 0, false), ...        % 直通，作为含噪参考
          makeOpt(1.0, 0, 0, false), ...      % 基本谱减：alpha=1, beta=0, 半波, 不平滑
          makeOpt(2.0, 0, 0, false), ...      % 仅过减因子
          makeOpt(2.0, 0.03, 0, false), ...   % 过减 + 谱底限
          makeOpt(2.0, 0.03, 0.6, false), ... % 过减 + 底限 + 平滑（改进谱减）
          makeOpt(2.0, 0.03, 0.6, true)};     % 全波整流
nCfg = numel(cfgOpt);
abl = struct('name', {}, 'snr_in', {}, 'snr', {}, 'snr_std', {}, 'delta', {}, 'delta_std', {}, ...
    'ssnr', {}, 'ssnr_std', {}, 'lsd', {}, 'lsd_std', {}, 'sfm', {}, 'sfm_std', {}, 'sk', {}, 'sk_std', {}, 'rms', {}, 'rms_std', {});
for c = 1:nCfg
    S = eval_speech_set(clean, P.fs, P.snr0, cfgOpt{c}, P.seeds);
    N = eval_noise_set(P.fs, cfgOpt{c}, 1:5);
    abl(c).name = cfgName{c};
    abl(c).snr_in = S.snr_in;
    abl(c).snr = S.snr;         abl(c).snr_std = S.snr_std;
    abl(c).delta = S.delta;     abl(c).delta_std = S.delta_std;
    abl(c).ssnr = S.ssnr;       abl(c).ssnr_std = S.ssnr_std;
    abl(c).lsd = S.lsd;         abl(c).lsd_std = S.lsd_std;
    abl(c).sfm = N.sfm;         abl(c).sfm_std = N.sfm_std;
    abl(c).sk = N.sk;           abl(c).sk_std = N.sk_std;
    abl(c).rms = N.rms;         abl(c).rms_std = N.rms_std;
end
noiseRef = eval_noise_set(P.fs, makeOpt(0,0,0,false), 1:5);

%% 4. 参数扫描（基准 SNR = 5 dB）
baseOpt = makeOpt(2.0, 0.03, 0.6, false);
aSweep = eval_param_scan(clean, P.fs, P.snr0, baseOpt, 'alpha', P.alphaList, P.seeds, 1:3);
bSweep = eval_param_scan(clean, P.fs, P.snr0, baseOpt, 'beta',  P.betaList,  P.seeds, 1:3);
lSweep = eval_param_scan(clean, P.fs, P.snr0, baseOpt, 'smooth', P.lamList, P.seeds, 1:3);

%% 5. 输入信噪比扫描：基本谱减 vs 改进谱减
snrSweep = struct();
snrSweep.snr_in = P.snrList;
flds = {'snr','snr_std','delta','delta_std','ssnr','ssnr_std','lsd','lsd_std'};
for f = 1:numel(flds)
    snrSweep.basic.(flds{f}) = zeros(1, numel(P.snrList));
    snrSweep.improved.(flds{f}) = zeros(1, numel(P.snrList));
end
for i = 1:numel(P.snrList)
    Sb = eval_speech_set(clean, P.fs, P.snrList(i), makeOpt(1,0,0,false), P.seeds);
    Si = eval_speech_set(clean, P.fs, P.snrList(i), makeOpt(2,0.03,0.6,false), P.seeds);
    for f = 1:numel(flds)
        snrSweep.basic.(flds{f})(i) = Sb.(flds{f});
        snrSweep.improved.(flds{f})(i) = Si.(flds{f});
    end
end

%% 5b. 不同输入信噪比下的 alpha 扫描（说明自适应 alpha 的必要性）
aSmall = [1.0 1.5 2.0 2.5 3.0];
snrAlpha = struct('snr', {}, 'alpha', {}, 'delta', {}, 'delta_std', {}, 'lsd', {}, 'lsd_std', {});
for si = 1:numel(P.snrList)
    snrAlpha(si).snr = P.snrList(si);
    snrAlpha(si).alpha = aSmall;
    snrAlpha(si).delta = zeros(1, numel(aSmall));
    snrAlpha(si).delta_std = zeros(1, numel(aSmall));
    snrAlpha(si).lsd = zeros(1, numel(aSmall));
    snrAlpha(si).lsd_std = zeros(1, numel(aSmall));
    for ai = 1:numel(aSmall)
        S = eval_speech_set(clean, P.fs, P.snrList(si), makeOpt(aSmall(ai),0.03,0.6,false), P.seeds);
        snrAlpha(si).delta(ai) = S.delta;
        snrAlpha(si).delta_std(ai) = S.delta_std;
        snrAlpha(si).lsd(ai) = S.lsd;
        snrAlpha(si).lsd_std(ai) = S.lsd_std;
    end
end

%% 6. 保存演示信号与试听音频
audioDir = fullfile(resDir, 'audio');
if ~exist(audioDir,'dir'), mkdir(audioDir); end
[~, ~, xDemo, sPadDemo] = eval_one(clean{1}, P.fs, P.snr0, 1001, makeOpt(0,0,0,false));
[~, yBasic]    = eval_one(clean{1}, P.fs, P.snr0, 1001, makeOpt(1,0,0,false));
[~, yImproved] = eval_one(clean{1}, P.fs, P.snr0, 1001, makeOpt(2,0.03,0.6,false));
[~, yFullwave] = eval_one(clean{1}, P.fs, P.snr0, 1001, makeOpt(2,0.03,0.6,true));
save(fullfile(resDir,'speech_demo.mat'), 'P', 'sPadDemo', 'xDemo', 'yBasic', 'yImproved', 'yFullwave');
demoName = {'noisy_speech1_5dB.wav','basic_speech1_5dB.wav','improved_speech1_5dB.wav','fullwave_speech1_5dB.wav'};
demoSig  = {xDemo, yBasic, yImproved, yFullwave};
for k = 1:4
    sig = demoSig{k};
    sig = sig * min(1, 0.99/max(abs(sig)));   % 试听文件整体缩放，避免削波
    audiowrite(fullfile(audioDir, demoName{k}), sig, P.fs);
end

% 纯噪声输入（4 s，固定种子），用于观察残余噪声与音乐噪声
rng(2026, 'twister');
nDemo = randn(4*P.fs, 1);
yNoiseBasic = specsub_enhance(nDemo, P.fs, makeOpt(1,0,0,false));
yNoiseA2    = specsub_enhance(nDemo, P.fs, makeOpt(2,0,0,false));
yNoiseImp   = specsub_enhance(nDemo, P.fs, makeOpt(2,0.03,0.6,false));
yNoiseFull  = specsub_enhance(nDemo, P.fs, makeOpt(2,0.03,0.6,true));
save(fullfile(resDir,'noise_demo.mat'), 'nDemo', 'yNoiseBasic', 'yNoiseA2', 'yNoiseImp', 'yNoiseFull');

%% 7. 保存结果与 Markdown 汇总
save(fullfile(resDir,'sim_results.mat'), 'P', 'abl', 'aSweep', 'bSweep', 'lSweep', 'snrSweep', 'snrAlpha', 'noiseRef');

fid = fopen(fullfile(resDir,'results_summary.md'), 'w', 'n', 'UTF-8');
fprintf(fid, '# 谱减法语音增强仿真结果汇总\n\n');
fprintf(fid, '- 采样率：%d Hz\n- 帧长：%d 点（%.0f ms）\n- 帧移：%d 点（%.0f ms）\n- FFT 点数：%d\n', ...
    P.fs, P.winLen, 1000*P.winLen/P.fs, P.hop, 1000*P.hop/P.fs, P.nfft);
fprintf(fid, '- 基准输入 SNR：%d dB\n- 重复次数：3 条语音 × 5 个噪声样本 = 15 次/配置\n- 表中数值均为均值 ± 标准差\n\n', P.snr0);

fprintf(fid, '## 表1 基准对比与消融实验\n\n');
fprintf(fid, '| 配置 | SNRout/dB | ΔSNR/dB | SSNR/dB | LSD/dB | SFM | SK | 残余噪声RMS |\n');
fprintf(fid, '|---|---|---|---|---|---|---|---|\n');
for c = 1:nCfg
    fprintf(fid, '| %s | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f | %.3f±%.3f | %.1f±%.1f | %.4f±%.4f |\n', ...
        abl(c).name, abl(c).snr, abl(c).snr_std, abl(c).delta, abl(c).delta_std, ...
        abl(c).ssnr, abl(c).ssnr_std, abl(c).lsd, abl(c).lsd_std, ...
        abl(c).sfm, abl(c).sfm_std, abl(c).sk, abl(c).sk_std, abl(c).rms, abl(c).rms_std);
end
fprintf(fid, '| 原始白噪声参考 | — | — | — | — | %.3f±%.3f | %.1f±%.1f | %.4f±%.4f |\n\n', ...
    noiseRef.sfm, noiseRef.sfm_std, noiseRef.sk, noiseRef.sk_std, noiseRef.rms, noiseRef.rms_std);

fprintf(fid, '## 表2 过减因子 alpha 扫描（beta=0.03, lambda=0.6）\n\n');
fprintf(fid, '| alpha | ΔSNR/dB | LSD/dB | SSNR/dB | SFM | SK |\n|---|---|---|---|---|---|\n');
for i = 1:numel(aSweep.x)
    fprintf(fid, '| %.1f | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f | %.3f±%.3f | %.1f±%.1f |\n', ...
        aSweep.x(i), aSweep.delta(i), aSweep.delta_std(i), aSweep.lsd(i), aSweep.lsd_std(i), ...
        aSweep.ssnr(i), aSweep.ssnr_std(i), aSweep.sfm(i), aSweep.sfm_std(i), aSweep.sk(i), aSweep.sk_std(i));
end

fprintf(fid, '\n## 表3 谱底限 beta 扫描（alpha=2, lambda=0.6）\n\n');
fprintf(fid, '| beta | ΔSNR/dB | LSD/dB | SSNR/dB | SFM | SK |\n|---|---|---|---|---|---|\n');
for i = 1:numel(bSweep.x)
    fprintf(fid, '| %.3f | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f | %.3f±%.3f | %.1f±%.1f |\n', ...
        bSweep.x(i), bSweep.delta(i), bSweep.delta_std(i), bSweep.lsd(i), bSweep.lsd_std(i), ...
        bSweep.ssnr(i), bSweep.ssnr_std(i), bSweep.sfm(i), bSweep.sfm_std(i), bSweep.sk(i), bSweep.sk_std(i));
end

fprintf(fid, '\n## 表4 帧间平滑因子 lambda 扫描（alpha=2, beta=0.03）\n\n');
fprintf(fid, '| lambda | ΔSNR/dB | LSD/dB | SSNR/dB | SFM | SK |\n|---|---|---|---|---|---|\n');
for i = 1:numel(lSweep.x)
    fprintf(fid, '| %.1f | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f | %.3f±%.3f | %.1f±%.1f |\n', ...
        lSweep.x(i), lSweep.delta(i), lSweep.delta_std(i), lSweep.lsd(i), lSweep.lsd_std(i), ...
        lSweep.ssnr(i), lSweep.ssnr_std(i), lSweep.sfm(i), lSweep.sfm_std(i), lSweep.sk(i), lSweep.sk_std(i));
end

fprintf(fid, '\n## 表5 不同输入信噪比下的基本谱减与改进谱减\n\n');
fprintf(fid, '| SNRin/dB | 基本ΔSNR/dB | 改进ΔSNR/dB | 基本LSD/dB | 改进LSD/dB | 基本SSNR/dB | 改进SSNR/dB |\n');
fprintf(fid, '|---|---|---|---|---|---|---|\n');
for i = 1:numel(P.snrList)
    fprintf(fid, '| %d | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f | %.2f±%.2f |\n', ...
        P.snrList(i), snrSweep.basic.delta(i), snrSweep.basic.delta_std(i), ...
        snrSweep.improved.delta(i), snrSweep.improved.delta_std(i), ...
        snrSweep.basic.lsd(i), snrSweep.basic.lsd_std(i), ...
        snrSweep.improved.lsd(i), snrSweep.improved.lsd_std(i), ...
        snrSweep.basic.ssnr(i), snrSweep.basic.ssnr_std(i), ...
        snrSweep.improved.ssnr(i), snrSweep.improved.ssnr_std(i));
end

fprintf(fid, '\n## 表6 不同输入信噪比下的 alpha 扫描（beta=0.03, lambda=0.6）\n\n');
fprintf(fid, '| SNRin/dB | alpha | ΔSNR/dB | LSD/dB |\n|---|---|---|---|\n');
for si = 1:numel(snrAlpha)
    for ai = 1:numel(snrAlpha(si).alpha)
        fprintf(fid, '| %d | %.1f | %.2f±%.2f | %.2f±%.2f |\n', snrAlpha(si).snr, snrAlpha(si).alpha(ai), ...
            snrAlpha(si).delta(ai), snrAlpha(si).delta_std(ai), snrAlpha(si).lsd(ai), snrAlpha(si).lsd_std(ai));
    end
end
fclose(fid);

disp('实验完成，结果已保存到 results 目录。');
