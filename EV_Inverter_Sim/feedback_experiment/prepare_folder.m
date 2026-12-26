function prepare_folder()
%PREPARE_FOLDER  Copy the unchanged code, models and data from the parent folder, so run_feedback can run here.
%   从上一级文件夹复制没有改动的代码、模型和数据，之后才能运行 run_feedback。已有的实验结果不受影响。
h=fileparts(mfilename('fullpath')); p=fileparts(h);
for d={'blocks','build','config','ml','models','opt','run','sens'}, copyfile(fullfile(p,d{1}),fullfile(h,d{1})); end
copyfile(fullfile(p,'ev_setup.m'),h); copyfile(fullfile(p,'results','dataset_all.csv'),fullfile(h,'results'));
for k={'GPR_*.mat','ANN_*.mat'}, copyfile(fullfile(p,'results','ml',k{1}),fullfile(h,'results','ml')); end
copyfile(fullfile(p,'results','opt','verify_v2.csv'),fullfile(h,'results','opt'));
disp('Ready. Now run: run_feedback');
end
