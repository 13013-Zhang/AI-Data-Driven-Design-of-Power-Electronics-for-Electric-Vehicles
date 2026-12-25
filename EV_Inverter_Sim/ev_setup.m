function root = ev_setup()
%EV_SETUP  把本工程的文件夹加入 MATLAB 路径（每次打开 MATLAB 后运行一次）
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root,'config'), fullfile(root,'build'), fullfile(root,'blocks'), fullfile(root,'run'), fullfile(root,'models'), fullfile(root,'ml'), fullfile(root,'opt'), fullfile(root,'sens'));
end
