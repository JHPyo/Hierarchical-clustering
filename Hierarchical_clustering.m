clear; clc; close all;

%% 1. Load data
data_table = readtable('Norm_behavior_3T.csv');

IDs  = string(data_table.ID);
Sex  = string(data_table.Sex);
data = table2array(data_table(:, 3:end));
var_names = string(data_table.Properties.VariableNames(3:end));

%% 2. Hierarchical clustering
Y = pdist(data, 'euclidean');
Z = linkage(Y, 'ward');

tmpfig = figure('Visible','off');
[~,~,outperm] = dendrogram(Z,0,'Orientation','bottom');
close(tmpfig);

ord = outperm(:);   % 필요하면 flip(outperm(:))로 바꿔서 좌우 뒤집기

data_ord = data(ord,:);
IDs_ord  = IDs(ord);
Sex_ord  = Sex(ord);

%% 3. Make 2 clusters
T = cluster(Z,'maxclust',2);   % original order, values are 1 or 2

%% 4. Decide which cluster is GP / PP from behavior columns
% Find avoidance / freezing columns automatically
var_lower = lower(var_names);

avoid_idx  = contains(var_lower, "avoid");
freeze_idx = contains(var_lower, "freez");

% Safety check
if ~any(avoid_idx)
    error('No avoidance-related columns found in variable names.');
end
if ~any(freeze_idx)
    warning('No freezing-related columns found. GP/PP will be decided only by avoidance.');
end

% Compute cluster-level score
idx1 = (T == 1);
idx2 = (T == 2);

avoid_mean_1 = mean(data(idx1, avoid_idx), 'all', 'omitnan');
avoid_mean_2 = mean(data(idx2, avoid_idx), 'all', 'omitnan');

if any(freeze_idx)
    freeze_mean_1 = mean(data(idx1, freeze_idx), 'all', 'omitnan');
    freeze_mean_2 = mean(data(idx2, freeze_idx), 'all', 'omitnan');
else
    freeze_mean_1 = 0;
    freeze_mean_2 = 0;
end

score1 = avoid_mean_1 - freeze_mean_1;
score2 = avoid_mean_2 - freeze_mean_2;

% Higher score = GP
if score1 > score2
    cluster_GP = 1;
    cluster_PP = 2;
else
    cluster_GP = 2;
    cluster_PP = 1;
end

fprintf('\nCluster assignment based on behavior:\n');
fprintf('Cluster %d = GP\n', cluster_GP);
fprintf('Cluster %d = PP\n', cluster_PP);
fprintf('score1 = %.4f, score2 = %.4f\n', score1, score2);

%% 5. Reordered group labels
T_ord = T(ord);

% group_num for display:
% 1 = PP, 2 = GP
group_num = nan(size(T_ord));
group_num(T_ord == cluster_PP) = 1;
group_num(T_ord == cluster_GP) = 2;

group_label_text = strings(size(T_ord));
group_label_text(group_num == 1) = "PP";
group_label_text(group_num == 2) = "GP";

%% 6. Sex to numeric
% 1 = M, 2 = F
sex_num = nan(size(Sex_ord));
sex_num(Sex_ord == "M") = 1;
sex_num(Sex_ord == "F") = 2;

%% 7. Main heatmap matrix
heat_mat = data_ord';   % rows = variables, cols = animals
nAnimals = size(heat_mat,2);
nVars    = size(heat_mat,1);

%% 8. Colormaps
% main heatmap colormap (replace with yours)
n = 256;
half = n/2;

blue_side = [linspace(0.35,1,half)', ...
             linspace(0.55,1,half)', ...
             linspace(0.75,1,half)'];

brown_side = [linspace(1.00,0.60,half)', ...
              linspace(1.00,0.45,half)', ...
              linspace(1.00,0.30,half)'];

main_cmap = [blue_side; brown_side];

% group colors: [PP; GP]
group_cmap = [
    1.00 0.00 0.00   % PP
    0.00 0.00 1.00   % GP
];

% sex colors: [M; F]
sex_cmap = [
    0.88 0.70 0.70   % M
    0.72 0.72 0.88   % F
];

%% 9. Figure layout
figure('Color',[0.92 0.92 0.92], ...
       'Units','normalized', ...
       'Position',[0.05 0.10 0.86 0.70]);

left_heat   = 0.13;
width_heat  = 0.76;

h_group     = 0.055;
h_sex       = 0.055;
h_heat      = 0.48;
h_dend      = 0.14;

gap_small   = 0.018;
gap_mid     = 0.02;

bottom_dend = 0.12;
bottom_heat = bottom_dend + h_dend + gap_mid;
bottom_sex  = bottom_heat + h_heat + gap_small;
bottom_group= bottom_sex + h_sex + gap_small;

w_rightbar  = 0.015;
x_rightbar  = left_heat + width_heat + 0.01;

%% 10. Group annotation bar
ax_group = axes('Position',[left_heat bottom_group width_heat h_group]);
imagesc(ax_group, group_num');
set(ax_group,'XTick',[],'YTick',1,'YTickLabel',{'Group'}, ...
    'TickLength',[0 0], 'Box','on', 'YDir','normal', ...
    'FontSize',14, 'LineWidth',1.2);
colormap(ax_group, group_cmap);
caxis(ax_group,[1 2]);

hold(ax_group,'on');
for x = 0.5:1:nAnimals+0.5
    plot(ax_group,[x x],[0.5 1.5],'Color',[0.2 0.2 0.2],'LineWidth',0.7);
end
hold(ax_group,'off');

%% 11. Sex annotation bar
ax_sex = axes('Position',[left_heat bottom_sex width_heat h_sex]);
imagesc(ax_sex, sex_num');
set(ax_sex,'XTick',[],'YTick',1,'YTickLabel',{'Sex'}, ...
    'TickLength',[0 0], 'Box','on', 'YDir','normal', ...
    'FontSize',14, 'LineWidth',1.2);
colormap(ax_sex, sex_cmap);
caxis(ax_sex,[1 2]);

hold(ax_sex,'on');
for x = 0.5:1:nAnimals+0.5
    plot(ax_sex,[x x],[0.5 1.5],'Color',[0.2 0.2 0.2],'LineWidth',0.7);
end
hold(ax_sex,'off');

%% 12. Main heatmap
ax_heat = axes('Position',[left_heat bottom_heat width_heat h_heat]);
imagesc(ax_heat, heat_mat);
set(ax_heat,'YDir','reverse', ...
    'XTick',[], ...
    'YTick',1:nVars, ...
    'YTickLabel',var_names, ...
    'TickLength',[0 0], ...
    'Box','on', ...
    'FontSize',13, ...
    'LineWidth',1.2);

colormap(ax_heat, main_cmap);

% For normalized data 0~1
caxis(ax_heat,[0 1]);

hold(ax_heat,'on');
for x = 0.5:1:nAnimals+0.5
    plot(ax_heat,[x x],[0.5 nVars+0.5],'Color',[0.20 0.20 0.20],'LineWidth',0.7);
end
for y = 0.5:1:nVars+0.5
    plot(ax_heat,[0.5 nAnimals+0.5],[y y],'Color',[0.20 0.20 0.20],'LineWidth',0.7);
end
hold(ax_heat,'off');

%% 13. Dendrogram with top-level 2-group coloring
ax_dend = axes('Position',[left_heat bottom_dend width_heat h_dend]);

[H,~,~] = dendrogram(Z, 0, ...
    'Orientation', 'bottom', ...
    'Reorder', ord);

axis(ax_dend, 'off')
set(ax_dend, 'Color', 'none')

% line thickness
for i = 1:numel(H)
    H(i).LineWidth = 1.0;
end

% group_num: reordered order, 1 = PP, 2 = GP
% find contiguous boundary between the two top groups
change_idx = find(diff(group_num) ~= 0, 1, 'first');

if isempty(change_idx)
    warning('group_num does not show a single PP/GP boundary. Dendrogram coloring may not work as intended.');
    boundary_x = NaN;
else
    boundary_x = change_idx + 0.5;
end

for i = 1:numel(H)
    xd = H(i).XData;
    xd = xd(~isnan(xd));

    xmin = min(xd);
    xmax = max(xd);

    if isempty(boundary_x)
        H(i).Color = [0.2 0.2 0.2];
    elseif xmax <= boundary_x
        H(i).Color = group_cmap(1,:);   % PP subtree
    elseif xmin >= boundary_x
        H(i).Color = group_cmap(2,:);   % GP subtree
    else
        H(i).Color = [0.25 0.25 0.25];  % top connecting branch
    end
end

%% 14. Right mini legend bars
ax_gmini = axes('Position',[x_rightbar bottom_group w_rightbar h_group]);
imagesc(ax_gmini, [1;2]);
set(ax_gmini,'XTick',[],'YTick',[1 2],'YTickLabel',{'PP','GP'}, ...
    'TickLength',[0 0], 'Box','on', 'YDir','normal', ...
    'YAxisLocation','right', ...
    'FontSize',12, 'LineWidth',1.0);
colormap(ax_gmini, group_cmap);
caxis(ax_gmini,[1 2]);

ax_smini = axes('Position',[x_rightbar bottom_sex w_rightbar h_sex]);
imagesc(ax_smini, [1;2]);
set(ax_smini,'XTick',[],'YTick',[1 2],'YTickLabel',{'M','F'}, ...
    'TickLength',[0 0], 'Box','on', 'YDir','normal', ...
    'YAxisLocation','right', ...
    'FontSize',12, 'LineWidth',1.0);
colormap(ax_smini, sex_cmap);
caxis(ax_smini,[1 2]);

cb = colorbar(ax_heat,'Position',[x_rightbar bottom_heat w_rightbar h_heat]);
cb.LineWidth = 1.0;
cb.TickDirection = 'out';
cb.Ticks = [0 0.5 1];
cb.TickLabels = {'0','0.5','1'};
cb.FontSize = 12;
%% 15. t-SNE 3D embedding
rng default   % reproducibility
Y2 = tsne(data, 'NumDimensions', 3);

% Convert original cluster labels T into display labels:
% display_group = 1 (PP), 2 (GP)
display_group = nan(size(T));
display_group(T == cluster_PP) = 1;
display_group(T == cluster_GP) = 2;

% Colors should match your group_cmap
pt_colors = group_cmap(display_group, :);

figure('Units','normalized','OuterPosition',[0.30 0.25 0.42 0.50]);
set(gcf, 'Color', 'w');
hold on

scatter3(Y2(:,1), Y2(:,2), Y2(:,3), 36, pt_colors, 'filled');

grid on
box on
axis square
view([160 30])

ax = gca;
ax.XTickLabel = [];
ax.YTickLabel = [];
ax.ZTickLabel = [];
ax.XAxis.TickLength = [0 0];
ax.YAxis.TickLength = [0 0];
ax.ZAxis.TickLength = [0 0];

title('3-D t-SNE Embedding', 'FontWeight', 'normal');

% Optional legend
h1 = scatter3(nan, nan, nan, 50, group_cmap(1,:), 'filled');
h2 = scatter3(nan, nan, nan, 50, group_cmap(2,:), 'filled');
legend([h1 h2], {'PP', 'GP'}, 'Location', 'best', 'Box', 'off');
%% 16. Silhouette analysis across multiple k
k_list = 2:6;
mean_sil = nan(size(k_list));
all_sil  = cell(size(k_list));
all_T    = cell(size(k_list));

figure('Color','w','Units','normalized','Position',[0.08 0.1 0.85 0.72]);

for ii = 1:numel(k_list)
    k = k_list(ii);

    % cluster assignment from hierarchical clustering
    T = cluster(Z, 'maxclust', k);
    all_T{ii} = T;

    % silhouette values
    s = silhouette(data, T, 'euclidean');
    all_sil{ii} = s;
    mean_sil(ii) = mean(s, 'omitnan');

    subplot(2,3,ii)
    silhouette(data, T, 'euclidean');
    title(sprintf('k = %d, mean silhouette = %.3f', k, mean_sil(ii)), 'FontWeight', 'normal');
    xlabel('Silhouette value');
    ylabel('Sample');
end

%% 17. Summary plot of mean silhouette
figure('Color','w','Units','normalized','Position',[0.2 0.2 0.42 0.42]);
plot(k_list, mean_sil, '-o', 'LineWidth', 1.8, 'MarkerSize', 7);
xlabel('Number of clusters (k)');
ylabel('Mean silhouette score');
title('Silhouette analysis', 'FontWeight', 'normal');
xlim([min(k_list) max(k_list)]);
grid on;
box off;

%% 18. Print best k
[best_val, best_idx] = max(mean_sil);
best_k = k_list(best_idx);

fprintf('\nSilhouette summary\n');
for ii = 1:numel(k_list)
    fprintf('k = %d : mean silhouette = %.4f\n', k_list(ii), mean_sil(ii));
end
fprintf('\nBest k by mean silhouette = %d (%.4f)\n', best_k, best_val);

%% 19. Optional: inspect k = 2 in detail
k_target = 2;
T2 = cluster(Z, 'maxclust', k_target);
s2 = silhouette(data, T2, 'euclidean');

figure('Color','w','Units','normalized','Position',[0.15 0.15 0.5 0.6]);
silhouette(data, T2, 'euclidean');
title(sprintf('Detailed silhouette plot for k = %d (mean = %.3f)', ...
      k_target, mean(s2,'omitnan')), 'FontWeight', 'normal');

%% 20 . Optional: reorder IDs and show cluster membership for k = 2
tmpfig = figure('Visible','off');
[~,~,outperm] = dendrogram(Z,0,'Orientation','left');
close(tmpfig);

ord = flip(outperm(:));

IDs_ord = IDs(ord);
T2_ord  = T2(ord);

result_table = table(IDs_ord, T2_ord, 'VariableNames', {'ID','Cluster_k2'});
disp(result_table);