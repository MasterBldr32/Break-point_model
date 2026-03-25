function new_L = trimL(curr_L, free_ang, brkpt_ang)
    % TRIML
    %
    % ARGUMENTS:
    %   [1] curr_L: current blade length
    %   [2] free_ang: angle of the free-end of the blade
    %   [3] brkpt_ang: theta coordinate of the break-point
    %
    % RETURNS:
    %   [1] new_L: new blade length
    %
    % DESCRIPTION:
    %   Calculates the new blade segment length when a break-point is
    %   encountered.


    % The new working blade length is found using two facts.
    %   [1] The instantaneous arc radius of the working segment is the 
    %       same as the overall arc radius at impact.
    %   [2] For any point along the arc, its arc angle is twice its
    %       polar angle

    % perform calculation
    new_L = curr_L - brkpt_ang * (curr_L/free_ang);
end