% make_figures.m
% 根据 main_experiment 保存的结果绘制论文插图（输出到 figures 目录）
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'code'));
figDir = fullfile(root,'figures');
resDir = fullfile(root,'results');
if ~exist(figDir,'dir'), mkdir(figDir); end
load(fullfile(resDir,'sim_results.mat'));   % P, abl, aSweep, bSweep, lSweep, snrSweep, noiseRef
load(fullfile(resDir,'speech_demo.mat'));   % sPadDemo, xDemo, yBasic, yImproved, yFullwave
load(fullfile(resDir,'noise_demo.mat'));    % nDemo, yNoiseBasic, yNoiseA2, yNoiseImp, yNoiseFull

set(0,'defaultAxesFontName','Microsoft YaHei');
set(0,'defaultTextFontName','Microsoft YaHei');
set(0,'defaultAxesFontSize',9);
set(0,'defaultTextFontSize',9);
set(0,'defaultLineLineWidth',1.1);
fs = P.fs; winLen = P.winLen; hop = P.hop; nfft = P.nfft;
w = hamming_win(winLen);

cBlue  = [0.00 0.45 0.74];
cRed   = [0.85 0.33 0.10];
cGreen = [0.47 0.67 0.19];
cGray  = [0.45 0.45 0.45];

%% 图2-1 谱减法语音增强流程框图
draw_flowchart(fullfile(figDir,'fig2_1_flow.png'));

%% 图4-1 纯净语音与含噪语音的波形及语谱图
Mc = stft_mag(sPadDemo, fs, winLen, hop, nfft, w);
Mx = stft_mag(xDemo, fs, winLen, hop, nfft, w);
refSpec = max(Mc(:));
tAxis = (0:numel(sPadDemo)-1)'/fs;
yl = 1.05*max(abs([sPadDemo; xDemo]));
fig = figure('Color','w','Position',[100 100 620 500]);
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
ax = nexttile; plot(ax, tAxis, sPadDemo, 'Color', cBlue); ylim(ax, [-yl yl]);
title(ax, '(a) 纯净语音波形'); ylabel(ax, '幅度'); xlabel(ax, '时间 / s'); grid(ax,'on');
ax = nexttile; plot(ax, tAxis, xDemo, 'Color', cRed); ylim(ax, [-yl yl]);
title(ax, '(b) 含噪语音波形（5 dB）'); ylabel(ax, '幅度'); xlabel(ax, '时间 / s'); grid(ax,'on');
ax = nexttile; spec_panel(ax, Mc, fs, hop, nfft, refSpec, [-80 0], '(c) 纯净语音语谱图');
ax = nexttile; spec_panel(ax, Mx, fs, hop, nfft, refSpec, [-80 0], '(d) 含噪语音语谱图');
cb = colorbar(ax); cb.Layout.Tile = 'east'; cb.Label.String = '电平 / dB';
exportgraphics(fig, fullfile(figDir,'fig4_1_clean_noisy.png'), 'Resolution', 300, 'BackgroundColor','white');
close(fig);

%% 图4-2 基本谱减、改进谱减与全波整流的输出语谱图
fig = figure('Color','w','Position',[100 100 660 235]);
tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
sigList = {yBasic, yImproved, yFullwave};
ttlList = {'(a) 基本谱减', '(b) 改进谱减', '(c) 全波整流'};
for k = 1:3
    ax = nexttile;
    spec_panel(ax, stft_mag(sigList{k}, fs, winLen, hop, nfft, w), fs, hop, nfft, refSpec, [-80 0], ttlList{k});
    if k > 1, ylabel(ax, ''); end
end
cb = colorbar(ax); cb.Layout.Tile = 'east'; cb.Label.String = '电平 / dB';
exportgraphics(fig, fullfile(figDir,'fig4_2_output_spec.png'), 'Resolution', 300, 'BackgroundColor','white');
close(fig);

%% 图4-3 纯噪声输入下的残余噪声语谱图
Mraw = stft_mag(nDemo, fs, winLen, hop, nfft, w);
refNoise = max(Mraw(:));
fig = figure('Color','w','Position',[100 100 660 235]);
tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
sigList = {yNoiseBasic, yNoiseA2, yNoiseImp};
ttlList = {'(a) 基本谱减', '(b) 仅过减因子（\alpha=2，\beta=0）', '(c) 改进谱减'};
for k = 1:3
    ax = nexttile;
    spec_panel(ax, stft_mag(sigList{k}, fs, winLen, hop, nfft, w), fs, hop, nfft, refNoise, [-80 0], ttlList{k});
    if k > 1, ylabel(ax, ''); end
end
cb = colorbar(ax); cb.Layout.Tile = 'east'; cb.Label.String = '电平 / dB';
exportgraphics(fig, fullfile(figDir,'fig4_3_residual_spec.png'), 'Resolution', 300, 'BackgroundColor','white');
close(fig);

%% 图4-4 残余噪声平均功率谱与单帧幅度谱
nSkip = round(0.2*fs/hop);
Praw = mean_spec(nDemo, fs, winLen, hop, nfft, w, nSkip);
Pb   = mean_spec(yNoiseBasic, fs, winLen, hop, nfft, w, nSkip);
Pa2  = mean_spec(yNoiseA2,   fs, winLen, hop, nfft, w, nSkip);
Pi   = mean_spec(yNoiseImp,  fs, winLen, hop, nfft, w, nSkip);
refP = max(Praw);
fAx = (0:nfft/2)' * fs / nfft / 1000;
fig = figure('Color','w','Position',[100 100 640 260]);
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
ax = nexttile;
plot(ax, fAx, 10*log10(Praw/refP), 'Color', cGray, 'LineStyle','--'); hold(ax,'on');
plot(ax, fAx, 10*log10(Pb/refP),   'Color', cBlue);
plot(ax, fAx, 10*log10(Pa2/refP),  'Color', cRed);
plot(ax, fAx, 10*log10(Pi/refP),   'Color', cGreen);
xlim(ax,[0 8]); ylim(ax,[-70 3]); grid(ax,'on');
xlabel(ax,'频率 / kHz'); ylabel(ax,'相对功率谱 / dB');
title(ax,'(a) 平均残余噪声功率谱');
legend(ax, {'原始白噪声','基本谱减','仅过减因子','改进谱减'}, 'Location','southwest', 'FontSize',7.5);

% 1 kHz 频点残余噪声幅度随时间的起伏（固定频点观察“音乐噪声”尖峰）
k0 = round(1000*nfft/fs) + 1;   % 对应 1 kHz 的频点序号
Mb = stft_mag(yNoiseBasic, fs, winLen, hop, nfft, w);
Ma = stft_mag(yNoiseA2, fs, winLen, hop, nfft, w);
Mi = stft_mag(yNoiseImp, fs, winLen, hop, nfft, w);
refF = max(Mraw(k0,:));
nF = size(Mraw,2);
tF = (0:nF-1)*hop/fs;
sel = nSkip+1:nF;
ax = nexttile;
plot(ax, tF(sel), 20*log10((Mraw(k0,sel)+1e-12)/refF), 'Color', cGray, 'LineStyle','--'); hold(ax,'on');
plot(ax, tF(sel), 20*log10((Mb(k0,sel)+1e-12)/refF),   'Color', cBlue);
plot(ax, tF(sel), 20*log10((Ma(k0,sel)+1e-12)/refF),   'Color', cRed);
plot(ax, tF(sel), 20*log10((Mi(k0,sel)+1e-12)/refF),   'Color', cGreen);
xlim(ax,[0.2 1.2]); ylim(ax,[-85 3]); grid(ax,'on');
xlabel(ax,'时间 / s'); ylabel(ax,'相对幅度 / dB');
title(ax,'(b) 1 kHz 频点残余幅度（0.2~1.2 s）');
exportgraphics(fig, fullfile(figDir,'fig4_4_residual_spectrum.png'), 'Resolution', 300, 'BackgroundColor','white');
close(fig);

%% 图4-5/4-6/4-7 参数扫描曲线
plot_scan_4panel(aSweep, aSweep.x, {}, '\alpha', noiseRef, 'fig4_5_alpha_scan.png', figDir);
betaTicks = {'0','0.001','0.003','0.01','0.03','0.05','0.10'};
plot_scan_4panel(bSweep, 1:numel(bSweep.x), betaTicks, '\beta', noiseRef, 'fig4_6_beta_scan.png', figDir);
plot_scan_4panel(lSweep, lSweep.x, {}, '\lambda', noiseRef, 'fig4_7_lambda_scan.png', figDir);

%% 图4-8 不同输入信噪比下的性能对比
x = snrSweep.snr_in;
fig = figure('Color','w','Position',[100 100 640 250]);
tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
ttl = {'(a) 信噪比改善量','(b) 对数谱失真','(c) 分段信噪比'};
fld = {'delta','lsd','ssnr'};
lab = {'\DeltaSNR / dB','LSD / dB','SSNR / dB'};
for k = 1:3
    ax = nexttile; hold(ax,'on');
    errorbar(ax, x, snrSweep.basic.(fld{k}), snrSweep.basic.([fld{k} '_std']), '-o', ...
        'Color', cBlue, 'MarkerFaceColor', cBlue, 'MarkerSize', 4, 'CapSize', 3);
    errorbar(ax, x, snrSweep.improved.(fld{k}), snrSweep.improved.([fld{k} '_std']), '-s', ...
        'Color', cRed, 'MarkerFaceColor', cRed, 'MarkerSize', 4, 'CapSize', 3);
    xlabel(ax,'输入信噪比 / dB'); ylabel(ax, lab{k}); title(ax, ttl{k}); grid(ax,'on');
    if k == 1, legend(ax, {'基本谱减','改进谱减'}, 'Location','northeast', 'FontSize',7.5); end
end
exportgraphics(fig, fullfile(figDir,'fig4_8_snr_sweep.png'), 'Resolution', 300, 'BackgroundColor','white');
close(fig);

disp('插图绘制完成，保存在 figures 目录。');

%% ================ 局部函数 ================
function spec_panel(ax, M, fs, hop, nfft, refMag, clim, ttl)
% 在指定坐标轴绘制语谱图（dB，相对公共参考幅度）
[K, nF] = size(M);
t = (0:nF-1)*hop/fs;
f = (0:K-1)'*fs/nfft;
dB = 20*log10(M + 1e-12) - 20*log10(refMag);
imagesc(ax, t, f/1000, dB);
axis(ax, 'xy'); xlim(ax, [0 max(t)]); ylim(ax, [0 8]);
caxis(ax, clim); colormap(ax, jet(256));
xlabel(ax, '时间 / s'); ylabel(ax, '频率 / kHz'); title(ax, ttl);
set(ax, 'Layer', 'top'); box(ax, 'on');
end

function P = mean_spec(sig, fs, winLen, hop, nfft, w, nSkip)
% 计算去掉起始段后的平均功率谱
M = stft_mag(sig, fs, winLen, hop, nfft, w);
M = M(:, nSkip+1:end);
P = mean(M.^2, 2);
end

function plot_scan_4panel(R, x, tickLabels, xlab, noiseRef, fname, figDir)
% 绘制单参数扫描的四联图：ΔSNR、LSD、SFM、SK
if isempty(tickLabels), x = R.x; end
cBlue = [0.00 0.45 0.74];
cRed  = [0.85 0.33 0.10];
fig = figure('Color','w','Position',[100 100 620 420]);
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
ttl = {'(a) 信噪比改善量','(b) 对数谱失真','(c) 残余噪声谱平坦度','(d) 残余噪声谱峰度'};
lab = {'\DeltaSNR / dB','LSD / dB','SFM','SK'};
fld = {'delta','lsd','sfm','sk'};
cols = {cBlue, cBlue, cRed, cRed};
for k = 1:4
    ax = nexttile; hold(ax,'on');
    errorbar(ax, x, R.(fld{k}), R.([fld{k} '_std']), '-o', ...
        'Color', cols{k}, 'MarkerFaceColor', cols{k}, 'MarkerSize', 4, 'CapSize', 3);
    xlabel(ax, xlab); ylabel(ax, lab{k}); title(ax, ttl{k}); grid(ax,'on');
    if ~isempty(tickLabels)
        xticks(ax, x); xticklabels(ax, tickLabels);
    end
    if k == 3, yline(ax, noiseRef.sfm, '--', 'Color', [0.6 0.6 0.6]); end
    if k == 4, yline(ax, noiseRef.sk,  '--', 'Color', [0.6 0.6 0.6]); end
end
exportgraphics(fig, fullfile(figDir, fname), 'Resolution', 300, 'BackgroundColor','white');
close(fig);
end

function draw_flowchart(outFile)
% 绘制谱减法语音增强流程框图
fig = figure('Color','w','Position',[100 100 640 352]);
ax = axes('Position',[0 0 1 1]); hold(ax,'on'); axis(ax,'off');
xlim(ax,[0 10]); ylim(ax,[0 5.5]);
boxes = {
  0.20, 3.90, 1.40, 0.80, sprintf('含噪语音\nx(n)');
  2.00, 3.90, 1.40, 0.80, sprintf('分帧加窗');
  3.80, 3.90, 1.60, 0.80, sprintf('FFT\nY(k,m)');
  5.80, 3.90, 1.90, 0.80, sprintf('谱减增益\nG(k,m)');
  8.10, 3.90, 1.70, 0.80, sprintf('帧间平滑\nG_s(k,m)');
  8.10, 1.40, 1.70, 0.80, sprintf('与带噪相位\n合成');
  6.30, 1.40, 1.30, 0.80, sprintf('IFFT');
  4.50, 1.40, 1.40, 0.80, sprintf('重叠相加');
  2.60, 1.40, 1.50, 0.80, sprintf('增强语音\n输出');
  1.80, 1.40, 1.90, 0.80, sprintf('噪声幅度谱估计\n|N(k)|');
  0.20, 1.40, 1.40, 0.80, sprintf('前导噪声段');
  5.80, 5.00, 1.90, 0.42, '参数 \alpha、\beta、整流方式'};
for i = 1:size(boxes,1)
    rectangle(ax,'Position',[boxes{i,1} boxes{i,2} boxes{i,3} boxes{i,4}], ...
        'Curvature',0.12,'EdgeColor',[0.2 0.2 0.2],'FaceColor',[0.94 0.96 0.98],'LineWidth',1.0);
    text(ax, boxes{i,1}+boxes{i,3}/2, boxes{i,2}+boxes{i,4}/2, boxes{i,5}, ...
        'HorizontalAlignment','center','VerticalAlignment','middle', ...
        'FontName','Microsoft YaHei','FontSize',8.2);
end
% 箭头
arr = [1.60 2.00 4.30 4.30; 3.40 3.80 4.30 4.30; 5.40 5.80 4.30 4.30; 7.70 8.10 4.30 4.30; ...
       8.95 8.95 3.90 2.20; 8.10 7.60 1.80 1.80; 6.30 5.90 1.80 1.80; 4.50 4.10 1.80 1.80; ...
       1.60 1.80 1.80 1.80; 3.70 6.10 2.20 3.90; 6.60 6.60 5.00 4.70];
for i = 1:size(arr,1)
    annotation('arrow','LineWidth',1.0,'Color',[0.2 0.2 0.2], ...
        'X', arr(i,1:2)/10, 'Y', arr(i,3:4)/5.5);
end
exportgraphics(fig, outFile, 'Resolution', 300, 'BackgroundColor','white');
close(fig);
end
