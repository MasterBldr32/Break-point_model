function [brkpt_index, free_ang] = brkptFind(pt_in, L)
    % BRKPTFIND
    %
    % ARGUMENTS:
    %   [1] pt_in: input array of points to check
    %   [2] L: current blade length
    %
    % RETURNS:
    %   [1] brkpt_index: array index of break-point in pt_in
    %   [2] free_ang: angular position of the free end at intersection
    %
    % DESCRIPTION:
    %   Finds the location of the break-point in the input array of points.


    % verify working coordinates are in polar form
    if(~pt_in(:, 5))
        pt_in = cart2pol(pt_in(:, 1), pt_in(:, 2));
    end

    % grab current polar coordinates from input points
    theta = pt_in(:, 1);
    rho = pt_in(:, 2);


    % Given a list of possible break-points, it is necessary to determine
    %   which the blade will impact first. To determine this, first
    %   calculate the arc diameter of each point given the current blade
    %   length. Because the arc diameter decreases during flexion, the
    %   point with the largest corresponding diameter will be the first to
    %   impact the blade.

    % create array of criteria
    %   arc diameter
    criteria = abs(rho./sin(theta));

    % first impact occurs at the point with the maximum criterion value
    logic_criteria = criteria == max(criteria);


    % Once the next break-point is identified, the corresponding angle
    %   of the free-end can be determined. The polar radius of the blade
    %   arc as a function of angle is known; the equation is defined in
    %   terms of the free-angle.

    % find index of the break-point
    brkpt_index = find(logic_criteria);

    % calculate free-end angle
    free_ang = (L/rho(brkpt_index)) * sin(theta(brkpt_index));

end