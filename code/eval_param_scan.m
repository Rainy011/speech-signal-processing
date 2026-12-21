function R = eval_param_scan(clean, fs, snr_db, optBase, paramName, values, seeds, noiseSeeds)
% 单参数扫描：返回各指标随参数变化的均值与标准差
n = numel(values);
R.x = values;
R.delta = zeros(1,n); R.delta_std = zeros(1,n);
R.ssnr = zeros(1,n);  R.ssnr_std = zeros(1,n);
R.lsd = zeros(1,n);   R.lsd_std = zeros(1,n);
R.sfm = zeros(1,n);   R.sfm_std = zeros(1,n);
R.sk = zeros(1,n);    R.sk_std = zeros(1,n);
for i = 1:n
    opt = optBase;
    opt.(paramName) = values(i);
    S = eval_speech_set(clean, fs, snr_db, opt, seeds);
    N = eval_noise_set(fs, opt, noiseSeeds);
    R.delta(i) = S.delta; R.delta_std(i) = S.delta_std;
    R.ssnr(i) = S.ssnr;   R.ssnr_std(i) = S.ssnr_std;
    R.lsd(i) = S.lsd;     R.lsd_std(i) = S.lsd_std;
    R.sfm(i) = N.sfm;     R.sfm_std(i) = N.sfm_std;
    R.sk(i) = N.sk;       R.sk_std(i) = N.sk_std;
end
end
