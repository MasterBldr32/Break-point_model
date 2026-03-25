function [clean_forw, clean_back] = ptFilter(pt_in, L)
    % PTFILTER
    %
    % ARGUMENTS:
    %   [1] pt_in: array of input points of format [u,v,x,y,isPolar]
    %   [2] L: blade length to filter against
    %
    % RETURNS:
    %   [1] clean_forw:
    %
    % DESCRIPTION:
    %   Checks each point against the deflection path of a blade of 
    %   length L. Path directionality is accounted for.


    % verify working coordinates are in polar form
    if(~pt_in(:, 5))
        pt_in = cart2pol(pt_in(:, 1), pt_in(:, 2));
    end


    % To determine if a point is in the deflection path, compare the 
    %   point radius to that of the free end at the same angle.

    % create logical array from filter condition
    theta = pt_in(:, 1);
    rho = pt_in(:, 2);
    logic_filter = rho <= (L./theta).*sin(theta);

    % remove points outside of path
    pt_clean = pt_in(logic_filter, :);

    % check new theta values for directionality
    theta = pt_clean(:, 1);
    logic_dir = theta >= 0;

    % group by direction
    clean_forw = pt_clean(logic_dir, :);
    clean_back = pt_clean(~logic_dir, :);
end