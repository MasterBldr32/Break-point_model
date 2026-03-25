function [x_out, y_out] = rotateXY(pt_in, angle)
    % ROTATEXY
    %
    % ARGUMENTS:
    %   [1] x_in: array of input x-coords
    %   [2] y_in: array of input y-coords
    %   [3] angle: angle (rad) by which to rotate
    %
    % RETURNS:
    %   [1] x_out: array of output x-coords
    %   [2] y_out: array of output y-coords
    %
    % DESCRIPTION:
    %   Rotates list of xy-coords points about the origin. Rotation is
    %   performed counter-clockwise by the given angle.


    % verify working coordinates are in cartesian form
    if(pt_in(:, 5))
        pt_in = pol2cart(pt_in(:, 1), pt_in(:, 2));
    end

    % number of coordinate points
    num_pt = size(pt_in, 1);

    % preallocate memory for outputs
    x_out = zeros(1, num_pt);
    y_out = zeros(1, num_pt);


    % roatation matrix
    R = [cos(angle), -sin(angle); sin(angle), cos(angle)];


    % roate each input point
    for i = 1:1:num_pt
        tmp = R * [pt_in(i, 1); pt_in(i, 2)];
        x_out(i) = tmp(1);
        y_out(i) = tmp(2); 
    end

end