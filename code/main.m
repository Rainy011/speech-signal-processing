% main.m
% 一键运行：完成全部仿真实验并绘制论文插图
root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
addpath(fullfile(root, 'code'));
main_experiment;
make_figures;
disp('全部完成：结果见 results 目录，插图见 figures 目录。');
