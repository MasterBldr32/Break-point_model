%% BREAKPOINT MODEL



%% SETUP


% clear workspace and command window
%   close all existing figures
clear;
clc;
close all;


% Import breakpoints from .pts file. Line-by-line format description:
%   [1] file creation date
%   [2] file creation time
%   [3] x-offset
%   [4] y-offset
%   [5] blade_angle
%
%   [7] first data pair; blade information
%       - blade length
%       - blade starting angle index
%   [8+] break-points

% prompt user to select file and
%   separate numeric data from header

[base, folder] = uigetfile("*.pts");
filename = fullfile(folder, base);
delim = ",";
tmp_in = importdata(filename, delim, 6);
data_in = tmp_in.data;

rel_root = extractBefore(folder,'\revised');
rel_path = extractAfter(folder,'\point_input');
rel_name = extractBefore(base,'.');

% extract blade length and angle
L = data_in(1, 1);
angle_index = data_in(1, 2);

% pop blade information from data
data_in = data_in(2:end, :);
num_in = size(data_in, 1);


% For each point, we need to track three pieces of information:
%   - the original value
%   - the value in the working coordinate system
%   - whether the working coordinate is currently in polar
%
% To achieve this, each point is stored as a collection of five numbers:
%   [1] first working coord     flag >> (0:cart, 1:polar)
%   [2] second working coord    flag >> (0:cart, 1:polar)
%   [3] original x-coord
%   [4] original y-coord
%   [5] flag indicating whether working coords are in polar form

% initialize space for reformatted input data in memory
pt_in = zeros(num_in, 5);

% format input data
for i = 1:1:num_in
    [pt_in(i, 1), pt_in(i, 2)] = cart2pol(data_in(i, 1), data_in(i, 2));
    pt_in(i, 3:4) = data_in(i, :);
    pt_in(i, 5) = 1;
end




%% LOOP LOGIC | INITIALIZE


% It is first necessary to filter out any points that fall outside
%   of the blade's path. The points are also separated into two
%   groups: forward and backward. A points group is determined by
%   whether intersection will occur from positive or negative theta.

% filter and group points
[pt_forw, pt_back] = ptFilter(pt_in, L);


% initialize termination flags for each direction
%   automatically set to 1 if no points in given direction
%   [1] stop_forw
%   [2] stop_back
stop_flag = [~size(pt_forw, 1), ~size(pt_back, 1)];

% trackers for number of break-points in each direction
%   guaranteed at least one break-point if direction is
%   being checked
num_track = [1, 1];
num_track = ~stop_flag.*num_track;


% Setup of for plotting. Memory is preallocated using the maximum possible
%   number of break-points. Plotting is also grouped into forward and
%   backward portions.

% plot resolution for each segment
res = 1000;

% preallocate memory for the forward portion
path_forw = zeros(res*size(pt_forw, 1), 2);
blade_forw = zeros(res*size(pt_forw, 1), 2);

% preallocate memory for the backward portion
path_back = zeros(res*size(pt_back, 1), 2);
blade_back = zeros(res*size(pt_back, 1), 2);




%% LOOP LOGIC


% Useful anonymous functions for matrix transformations
%   [1] rot_mat: rotation matrix
%   [2] trans_mat: translation matrix

% define matrix transformations
rot_mat = @(angle) [cos(angle), -sin(angle), 0; sin(angle), cos(angle), 0; 0, 0, 1];
trans_mat = @(x, y) [1, 0, x; 0, 1, y; 0, 0, 1];


% outermost loop for checking forward (1) and backward (2) directions
for i = [1,2]


    % Initialize tracking variables

    % current free length of the blade
    curr_L = L;

    % starting angle of the free end in the working coordinate system
    ang_start = 0;

    % matrix for transforming out of working coords back into
    %   the original cartesian fram
    %   initialized as the 3x3 identity matrix
    plot_shift = eye(3);

    % list of points yet to be checked
    if i == 1
        pt_check = pt_forw;
        path_plot = path_forw;
        blade_plot = blade_forw;
    else
        pt_check = pt_back;
        path_plot = path_back;
        blade_plot = blade_back;
    end

    % initialize or clear break-point tracking list
    brkpt_track = [];


    % break-point processing loop
    while(~stop_flag(i))

        
        % The first step is to identify the next break-point from the
        %   remaining options, extract it, and update all trackers
        %   accordingly.
        
        % find the next break-point to impact
        [brkpt_index, free_ang] = brkptFind(pt_check, curr_L);

        % add break-point to tracking list
        brkpt_track(num_track(i), :) = pt_check(brkpt_index, :);


        % plot deformation and path for this segment
        plot_start = (num_track(i)-1)*res + 1;
        plot_end = num_track(i)*res;

        [path_plot(plot_start:plot_end, :), blade_plot(plot_start:plot_end, :)]...
            = genPlotPts(ang_start, free_ang, curr_L, res, plot_shift);

        % update start angle for next loop
        ang_start = free_ang - brkpt_track(num_track(i), 1);


        % update point trackers
        %   removes found break-point from list of remaining points
        pt_check = [pt_check(1:brkpt_index-1, :); pt_check(brkpt_index+1:end, :)];
        last_brkpt = brkpt_track(num_track(i), :);



        % update working blade segment length
        curr_L = trimL(curr_L, free_ang, last_brkpt(1));


        
        % Adjust working coordinate system

        % convert remaining points to working cartesian coordinates
        [pt_check(:, 1), pt_check(:, 2)] = pol2cart(pt_check(:, 1), pt_check(:, 2));
        [last_brkpt(1), last_brkpt(2)] = pol2cart(last_brkpt(1), last_brkpt(2));

        % adjust polar flag
        pt_check(:, 5) = 0;
        last_brkpt(5) = 0;

        % shift working coordinates by break-point location
        pt_check(:, 1:2) = pt_check(:, 1:2) - last_brkpt(1:2);
        plot_shift = trans_mat(-last_brkpt(1), -last_brkpt(2)) * plot_shift;

        % convert break-point coordinate back to polar
        [last_brkpt(1), last_brkpt(2)] = cart2pol(last_brkpt(1), last_brkpt(2));
        last_brkpt(5) = 1;

        % rotate working coordinates about break-point
        [pt_check(:, 1), pt_check(:, 2)] = rotateXY(pt_check, -2*last_brkpt(1));
        plot_shift = rot_mat(-2*last_brkpt(1)) * plot_shift;
 
        % convert working coordinates back to polar
        [pt_check(:, 1), pt_check(:, 2)] = cart2pol(pt_check(:, 1), pt_check(:, 2));
        pt_check(:, 5) = 1;


        % apply filter
        if (i==1)
            [pt_check, tmp] = ptFilter(pt_check, curr_L);
        else
            [tmp, pt_check] = ptFilter(pt_check, curr_L);
        end
        

        % update flag
        if (size(pt_check, 1) == 0)

            % no more points to check
            %   stop looping
            stop_flag(i) = 1;
        else

            % guaranteed at least one more break-point
            num_track(i) = num_track(i) + 1;
        end

    end


    % plot deformation and path for this segment
    plot_start = num_track(i)*res + 1;
    plot_end = (num_track(i)+1)*res;

    ang_end = ang_start + (pi/2)*(-1)^(i-1);

    [path_plot(plot_start:plot_end, :), blade_plot(plot_start:plot_end, :)]...
        = genPlotPts(ang_start, ang_end, curr_L, res, plot_shift);


    % remove any all zero rows from path plots
    %   use the same filter for blade plot to preserve
    %   first entry
    rm_zero_row = any(path_plot, 2);
    path_plot = path_plot(rm_zero_row, :);
    blade_plot = blade_plot(rm_zero_row, :);


    % save break-points in correct group
    if i == 1
        brkpt_forw = brkpt_track;
        path_forw = path_plot;
        blade_forw = blade_plot;
    else
        brkpt_back = brkpt_track;
        path_back = path_plot;
        blade_back = blade_plot;
    end

end


brkpt_forw
brkpt_back




%% GENERATE PLOT



% For the target overlay, assume data is provided relative to the same
%   origin as the fixed end of the blade.

% [base, folder] = uigetfile("*.csv");
% filename = fullfile(folder, base);
file_data = strcat(rel_root,'\data',rel_path,rel_name,'.csv');
data_in = readmatrix(file_data);
data_in(:, 3) = 0;

% [base, folder] = uigetfile("*.csv");
% filename = fullfile(folder, base);
file_angle = strcat(rel_root,'\data',rel_path,'angle\',rel_name,'.csv');
blade_angle = readmatrix(file_angle);

% prompt = questdlg("Which result would you like to see?", ...
%     "Results Option", ...
%     "Ideal", "Real", "Ideal");
prompt = "Real";

switch prompt
    case "Ideal"
        result_type = 'ideal';
    case "Real"
        result_type = 'real';
end

%%
test_data = rot_mat(-blade_angle(angle_index))*data_in';
xoffset = test_data(1,angle_index) - L
yoffset = test_data(2,angle_index)
[blade_angle(angle_index), rad2deg(blade_angle(angle_index))]
test_data = test_data - [xoffset; yoffset; 0];
[test_data(1, end),test_data(2, end)]

close all;

check_char = extractAfter(rel_name,'_');
if (check_char(1) == 'p')
    rel_name_start = extractBefore(rel_name, '_');
    rel_name_end = extractAfter(extractAfter(rel_name, '_'), '_');
    isPalmar = 1;

    file_resultA = strcat(rel_root, '\results', rel_path, result_type, '\', rel_name_start,'_palmarA_', rel_name_end, '_', result_type, '.csv');
    resultA = readmatrix(file_resultA) + [L, 0];

    file_resultB = strcat(rel_root, '\results', rel_path, result_type, '\', rel_name_start,'_palmarB_', rel_name_end, '_', result_type, '.csv');
    resultB = readmatrix(file_resultB) + [L, 0];
else
    isPalmar = 0;
    
    file_result = strcat(rel_root, '\results', rel_path, result_type, '\', rel_name, '_', result_type, '.csv');
    result = readmatrix(file_result) + [L, 0];
end

% file_fig = strcat(rel_root, '\results', rel_path, 'figures\', rel_name, '_', result_type, '.png');

%%
% out_folder = uigetdir();
out_folder = 'C:\Users\osvre\OneDrive - The Pennsylvania State University\Thesis\Figures\Ch3-Results\Model-Target';
% out_base = 'break-point-demo.png';
% file_fig = fullfile(out_folder, out_base);
file_fig = fullfile(out_folder, strcat(rel_name, '.png'));


%% create figure
f = figure;
hold on;
grid on;
box on;

% setup border and aspect ratio
spacer = L + .1;
%ylim([-L, L]);
xlim([-.2*spacer, 1.6*spacer]);
daspect([1 1 1]);
%pbaspect([1 1 1]);

% % setup border and aspect ratio
% spacer = L + .1;
% pbaspect([1 1 1]);
% ylim([-.4, 0.8]);
% xlim([-.1, 1.1]);

% plot path
plot(path_forw(:, 1), path_forw(:, 2), 'blue', 'LineStyle', '--', 'LineWidth', 1.5, 'DisplayName', 'Predicted Free-end Path');
plot(path_back(:, 1), path_back(:, 2), 'blue', 'LineStyle', '--', 'LineWidth', 1.5, 'HandleVisibility','off');

% plot blade
scatter(blade_forw(:, 1), blade_forw(:, 2), 2, 'filled', 'MarkerFaceColor','#0EA10E', 'DisplayName', 'Predicted Blade Deformation');
scatter(blade_back(:, 1), blade_back(:, 2), 2, 'filled', 'MarkerFaceColor','#0EA10E', 'HandleVisibility','off');

% target curves
scatter(test_data(1, :), test_data(2, :), 5, 'filled', 'DisplayName', 'Target Curve', 'MarkerFaceColor', '#FFA805');

% break-points
try
    scatter(brkpt_forw(:, 3), brkpt_forw(:, 4), 30, 'filled', 'red', 'DisplayName', 'Break-points');
catch err
    fprintf("\nNo forward break-points\n");
end

try
    scatter(brkpt_back(:, 3), brkpt_back(:, 4), 30, 'filled', 'red', 'HandleVisibility','off');
catch err
    fprintf("\nNo backward break-points\n");
end

lgd = legend;
lgd.FontSize = 14;
lgd.Interpreter = 'latex';

% results
% if (isPalmar)
%     scatter(resultA(:,1), resultA(:,2), 'MarkerEdgeColor', '#A305FF', 'DisplayName', 'Palmar Side A Results');
%     scatter(resultB(:,1), resultB(:,2), '+', 'MarkerEdgeColor', '#A305FF', 'DisplayName', 'Palmar Side B Results');
% else
%     scatter(result(:,1), result(:,2), 'MarkerEdgeColor', '#A305FF', 'DisplayName', 'Dorsal Results');
% end


% export figure
exportgraphics(f, file_fig);




%% ERROR ANALYSIS %%

norm_by = 10/L;

switch rel_name
    case {'AS-inc_dorsal_DIP', 'AS-inc_palmar_DIP'}
        start_index = 18;
    case {'AS-inc_dorsal_PIP', 'AS-inc_palmar_PIP'}
        start_index = 21;
    case {'Circ_dorsal_PIP', 'Circ_palmar_PIP'}
        start_index = 21;
    otherwise
        start_index = 1;
end

if (isPalmar)
    end_index = length(resultA(:, 1));
else
    end_index = length(result(:, 1));
end

if (isPalmar)
    resultA = resultA(start_index:end_index, :);
    resultB = resultB(start_index:end_index, :);

    resultA_forw = resultA(:, 2) >= 0;
    resultA_back = resultA(~resultA_forw, :);
    resultA_forw = resultA(resultA_forw, :);

    resultB_forw = resultB(:, 2) >= 0;
    resultB_back = resultB(~resultB_forw, :);
    resultB_forw = resultB(resultB_forw, :);

    %size_result = length(resultA(:, 1));

    % test_back = path_back(:, 1) <= test_data(1, 1);
    test_back = path_back(:, 1) <= resultA(1, 1);
    cut_back = find(test_back, 1, 'first')
    
    % test_forw = path_forw(:, 1) <= test_data(1, end);
    test_forw = path_forw(:, 1) <= resultA(end, 1);
    cut_forw = find(test_forw, 1, 'first')
    
    model_data = [flip(path_back(1:cut_back,:),1);path_forw(1:cut_forw,:)];

    interp_resultA = zeros(length(model_data(:, 1)), 2);
    interp_resultA(:, 1) = model_data(:, 1);

    interp_resultB = zeros(length(model_data(:, 1)), 2);
    interp_resultB(:, 1) = model_data(:, 1);
    

    if (~isempty(resultA_back(:, 1)) && ~isempty(resultB_back(:, 1)))
        interp_resultA(:, 2) = [...
            interp1(resultA_back(:, 1), resultA_back(:, 2), flip(path_back(1:cut_back,1)), 'spline');...
            interp1(resultA_forw(:, 1), resultA_forw(:, 2), path_forw(1:cut_forw,1), 'spline')];

        interp_resultB(:, 2) = [...
            interp1(resultB_back(:, 1), resultB_back(:, 2), flip(path_back(1:cut_back,1)), 'spline');...
            interp1(resultB_forw(:, 1), resultB_forw(:, 2), path_forw(1:cut_forw,1), 'spline')];
    else
        interp_resultA(:, 2) = interp1(resultA(:, 1), resultA(:, 2), model_data(:, 1), 'spline');
        interp_resultB(:, 2) = interp1(resultB(:, 1), resultB(:, 2), model_data(:, 1), 'spline');
    end



    % % create figure
    % f = figure;
    % hold on;
    % grid on;
    % box on;
    % 
    % % setup border and aspect ratio
    % spacer = L + .1;
    % ylim([-spacer, spacer]);
    % xlim([-.5*spacer, 1.5*spacer]);
    % pbaspect([1 1 1]);
    % 
    % scatter(resultA(:, 1), resultA(:, 2))
    % scatter(interp_resultA(:, 1), interp_resultA(:, 2))
    % scatter(model_data(:, 1), model_data(:, 2))
    % plot(path_forw(:, 1), path_forw(:, 2), 'blue');
    % plot(path_back(:, 1), path_back(:, 2), 'blue');




    fdA = frechetDistance(interp_resultA, model_data);
    fdB = frechetDistance(interp_resultB, model_data);

    [fdA, fdA.*norm_by]
    [fdB, fdB.*norm_by]

else
    result = result(start_index:end_index, :);

    result_forw = result(:, 2) >= 0;
    result_back = result(~result_forw, :);
    result_forw = result(result_forw, :);


    % test_back = path_back(:, 1) <= test_data(1, 1);
    test_back = path_back(:, 1) <= result(1, 1);
    cut_back = find(test_back, 1, 'first')
    
    % test_forw = path_forw(:, 1) <= test_data(1, end);
    test_forw = path_forw(:, 1) <= result(end, 1);
    cut_forw = find(test_forw, 1, 'first')
    
    model_data = [flip(path_back(1:cut_back,:),1);path_forw(1:cut_forw,:)];
    %model_data = [flip(path_back);path_forw];

    interp_result = zeros(length(model_data(:, 1)), 2);
    interp_result(:, 1) = model_data(:, 1);
    %interp_result(:, 2) = interp1(result(:, 1), result(:, 2), model_data(:, 1), 'spline');

    if (~isempty(result_back(:, 1)))
        interp_result(:, 2) = [...
            interp1(result_back(:, 1), result_back(:, 2), flip(path_back(1:cut_back,1)), 'spline');...
            interp1(result_forw(:, 1), result_forw(:, 2), path_forw(1:cut_forw,1), 'spline')];
    else
        interp_result(:, 2) = interp1(result(:, 1), result(:, 2), model_data(:, 1), 'spline');
    end
    


    % % create figure
    % f = figure;
    % hold on;
    % grid on;
    % box on;
    % 
    % % setup border and aspect ratio
    % spacer = L + .1;
    % ylim([-spacer, spacer]);
    % xlim([-.5*spacer, 1.5*spacer]);
    % pbaspect([1 1 1]);
    % 
    % scatter(result(:, 1), result(:, 2))
    % scatter(interp_result(:, 1), interp_result(:, 2))
    % scatter(model_data(:, 1), model_data(:, 2))
    % plot(path_forw(:, 1), path_forw(:, 2), 'blue');
    % plot(path_back(:, 1), path_back(:, 2), 'blue');


    fd = frechetDistance(interp_result, model_data, [], true);
    [fd, fd.*norm_by]

end