close all; clear; clc;

%% 准备实验数据
% 将当前文件夹及其所有子文件夹添加到 MATLAB 搜索路径，确保可以调用自定义函数
addpath(genpath(pwd));

% 定义数据文件名和路径，加载实验数据
data_name = 'USAF_red'; % 数据名称
data_dir = ['Data\' data_name '.mat']; % 数据文件路径
load(data_dir); % 加载 .mat 文件，包含低分辨率图像 imlow_HDR 等数据，具体结构参考 data_description.txt

% SeqSaveData; % 已注释，可能用于按顺序保存或预处理数据

% 设置显示模式，决定如何显示低分辨率原始图像
is_show = 'center'; % 'center' 显示第一张图像，'all' 动态显示所有图像

% 显示第一张低分辨率图像
imshow(imlow_HDR(:,:,112),[]);

% 根据 is_show 的值显示图像
if strcmp(is_show,'center')
    % 显示第一张图像
    figure(1);
    set(gcf,'outerposition',get(0,'ScreenSize')); % 最大化图形窗口
    imshow(imlow_HDR(:,:,1),[]); % 显示图像
    title(['raw image ' num2str(1)]); % 设置标题为“raw image 1”
elseif strcmp(is_show,'all')
    % 动态显示所有低分辨率图像
    for k = 1:size(imlow_HDR,3)
        figure(1);
        set(gcf,'outerposition',get(0,'ScreenSize')); % 最大化图形窗口
        imshow(imlow_HDR(:,:,k),[]); % 显示第 k 张图像
        title(['raw image ' num2str(k)]); % 设置标题为“raw image k”
        pause(0.1); % 暂停 0.1 秒以便观察
    end
end

% 定义光学实验参数
wlength = 6.500e-07; % 光波波长（650 纳米）
z = 0; % 样本平面到物镜的距离
theta = 0; % 照明角度
aberration = 0; % 光学系统像差
xint = 0; % 初始 LED 的 x 坐标偏移
yint = 0; % 初始 LED 的 y 坐标偏移

%% 设置实验参数
% 定义 LED 阵列参数
xstart = 18; % 初始 LED 的 x 坐标
ystart = 20; % 初始 LED 的 y 坐标
arraysize = 15; % LED 阵列的边长（15×15 矩阵）
[xlocation, ylocation] = LED_location(xstart, ystart, arraysize); % 调用自定义函数计算每个 LED 的坐标（由内向外旋转排列）

% 定义光学系统参数
H = 113; % LED 到样本的距离（毫米）
LEDp = 4; % 相邻 LED 之间的距离（毫米）
nglass = 1.52; % 玻璃基板的折射率
t = 1; % 玻璃基板的厚度（毫米）

% 计算光波向量和照明数值孔径
[kx, ky, NAt] = k_vector(xlocation-xstart, ylocation-ystart, H, LEDp, nglass, t, theta, xint, yint, arraysize^2);
% kx, ky 为光波向量分量，NAt 为照明数值孔径，调用自定义函数 k_vector

%% 使用傅里叶叠层显微术 (FPM) 算法进行重建
% 设置重建参数
NA = 0.1; % 物镜数值孔径
spsize = 1.845e-6; % 低分辨率图像在样本平面上的像素尺寸（1.845 微米）
upsmp_ratio = 4; % 上采样比率
psize = spsize/upsmp_ratio; % 高分辨率图像的像素尺寸（0.46125 微米）

% 设置 FPM 算法的迭代参数
opts.loopnum = 10; % 迭代次数
opts.alpha = 1; % 值为 1 时使用 ePIE 算法，其他值使用 rPIE 算法
opts.beta = 1; % 同上，控制算法类型
opts.gamma_obj = 1; % 目标更新的步长
opts.gamma_p = 1; % 瞳孔更新的步长
opts.eta_obj = 0.2; % 目标更新的动量步长
opts.eta_p = 0.2; % 瞳孔更新的动量步长
opts.T = 1; % 每隔 T 张图像执行一次动量更新
opts.aberration = aberration; % 预校准的像差（此处为 0）

% 选择用于重建的图像和光波向量
used_idx = 1:1:arraysize^2; % 使用所有图像（1 到 225）
imlow_used = imlow_HDR(:,:,used_idx); % 提取用于重建的低分辨率图像
kx_used = kx(used_idx); % 提取对应的光波向量 x 分量
ky_used = ky(used_idx); % 提取对应的光波向量 y 分量

% 执行 FPM 重建
[him, tt, fprobe, imlow_HDR1] = himrecover(imlow_used, kx_used, ky_used, NA, wlength, spsize, psize, z, opts);
% him: 重建的高分辨率图像（复数，包含幅度和相位）
% tt: 迭代过程中的中间数据
% fprobe: 重建的瞳孔函数
% imlow_HDR1: 处理后的低分辨率图像
% himrecover 为自定义函数，执行 FPM 算法

% 显示重建结果
figure;
set(gcf,'outerposition',get(0,'ScreenSize')); % 最大化图形窗口
subplot(121); imshow(abs(him(50:end-50,50:end-50)),[]); title('Amplitude'); % 显示图像幅度，裁剪边缘 50 像素
subplot(122); imshow(angle(him(50:end-50,50:end-50)),[]); title('Phase'); % 显示图像相位，裁剪边缘 50 像素

% 输出关键参数
disp(['波长: ',num2str(wlength.*1e+9),' 纳米, 迭代次数: ',num2str(opts.loopnum)]);
disp(['最大照明数值孔径 = ',num2str(max(NAt(used_idx)))]);

%% 保存结果
% 创建输出文件夹并保存重建结果
out_dir = 'Results'; % 输出文件夹
mkdir(out_dir); % 创建文件夹（如果不存在）
addpath(out_dir); % 添加到 MATLAB 路径
out_name = [data_name '_result.mat']; % 输出文件名
save([out_dir,'\',out_name],'him','fprobe','tt','imlow_HDR1'); % 保存高分辨率图像、瞳孔函数等