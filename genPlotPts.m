function [path_pts, blade_pts] = genPlotPts(start_ang, free_ang, L, res, plot_shift)
    % GENPLOTPTS
    %
    % ARGUMENTS:
    %   [1] start_ang: starting angle for the polar plot
    %   [2] free_ang: current angle of the free end
    %   [3] L: blade length
    %   [4] res: plot resolution
    %   [5] plot_shift: affine transformation matrix
    %
    % RETURNS:
    %   [1] path_pts: list of cartesian points for the free end path
    %   [2] blade_pts: list of cartesion points for the deformed blade
    %
    % DESCRIPTION:
    %   Generates list of plot points for the blade, at break-point impact,
    %   and the path the free-end took to get there.


    % Plot points are first generated in polar form

    % generate path plot points
    theta_path = linspace(start_ang, free_ang, res);
    rho_path = (L./theta_path).*sin(theta_path);

    % correct for zero angle case
    if (start_ang == 0)
        rho_path(1) = L;
    end

    % generate blade plot points
    theta_blade = linspace(0, free_ang, res);
    rho_blade = (L./free_ang).*sin(theta_blade);


    % The plot points are now converted into cartesian form and returned to
    %   the program.

    % preallocate memory for output
    path_pts = zeros(res, 2);
    blade_pts = zeros(res, 2);

    % transform to cartesian
    [path_pts(:, 1), path_pts(:, 2)] = pol2cart(theta_path, rho_path);
    [blade_pts(:, 1), blade_pts(:, 2)] = pol2cart(theta_blade, rho_blade);

    % affine transformation
    tmp_path = plot_shift\[path_pts(:, 1)'; path_pts(:, 2)'; repelem(1, res)];
    tmp_blade = plot_shift\[blade_pts(:, 1)'; blade_pts(:, 2)'; repelem(1, res)];

    path_pts(:, 1) = tmp_path(1, :);
    path_pts(:, 2) = tmp_path(2, :);
    blade_pts(:, 1) = tmp_blade(1, :);
    blade_pts(:, 2) = tmp_blade(2, :);
end