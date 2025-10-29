function fig = initializeVisualization(parkingArea, flightPath, config)
%% initializeVisualization - Sets up the visualization environment
% Input: parkingArea - parking area structure
%        flightPath - flight path waypoints
%        config - configuration structure
% Output: fig - figure structure with handles

    fig = struct();
    fig.main = figure('Name', 'UAV Smart Parking Detection', ...
                      'Position', [100, 100, 1400, 800], ...
                      'Color', 'w');
    
    %% Main 3D View
    fig.ax3d = subplot(2, 2, [1, 3]);
    hold on; grid on; axis equal;
    xlabel('X (m)'); ylabel('Y (m)'); zlabel('Altitude (m)');
    title('UAV Flight Mission - 3D View');
    view(45, 30);
    
    % Plot parking area ground
    drawParkingArea(fig.ax3d, parkingArea, config);
    
    % Plot flight path (only if not using adaptive planning)
    if ~strcmp(config.pathType, 'adaptive')
        fig.pathLine = plot3(flightPath(:,1), flightPath(:,2), flightPath(:,3), ...
                             'b--', 'LineWidth', 1.5, 'DisplayName', 'Planned Path');
        
        % Plot waypoints
        scatter3(flightPath(:,1), flightPath(:,2), flightPath(:,3), ...
                 50, 'bo', 'filled', 'DisplayName', 'Waypoints');
    else
        % For adaptive planning, create empty plot that will be updated
        fig.pathLine = plot3(0, 0, 0, 'b--', 'LineWidth', 1.5, ...
                            'DisplayName', 'Potential Waypoints', 'Visible', 'off');
        fprintf('  Adaptive mode: Path will be determined dynamically\n');
    end
    
    % Initialize UAV marker
    fig.uavMarker = plot3(0, 0, 0, 'ro', 'MarkerSize', 15, ...
                          'MarkerFaceColor', 'r', 'LineWidth', 2, ...
                          'DisplayName', 'UAV');
    
    % Initialize trajectory line
    fig.trajectory = plot3(0, 0, 0, 'r-', 'LineWidth', 2, ...
                           'DisplayName', 'Actual Trajectory');
    
    % Camera FOV indicator
    fig.fovIndicator = plot3(0, 0, 0, 'g-', 'LineWidth', 1.5);
    
    legend('Location', 'northeast');
    
    % Set axis limits
    xlim([0, parkingArea.dimensions(1)]);
    ylim([0, parkingArea.dimensions(2)]);
    zlim([0, config.cruiseAltitude * 1.5]);
    
    %% Parking Occupancy View (Top)
    fig.axOccupancy = subplot(2, 2, 2);
    fig.occupancyImage = imagesc(parkingArea.occupancyMatrix');
    colormap(fig.axOccupancy, [0.2 0.8 0.2; 0.8 0.2 0.2]); % Green/Red
    colorbar('Ticks', [0.25, 0.75], 'TickLabels', {'Empty', 'Occupied'});
    title('Ground Truth - Parking Occupancy');
    xlabel('Row'); ylabel('Column');
    axis equal tight;
    
    %% Detection Results View (Bottom)
    fig.axDetection = subplot(2, 2, 4);
    detectionMatrix = NaN(size(parkingArea.occupancyMatrix));
    fig.detectionImage = imagesc(detectionMatrix');
    colormap(fig.axDetection, [0.2 0.8 0.2; 0.8 0.2 0.2; 0.7 0.7 0.7]);
    colorbar('Ticks', [0.17, 0.5, 0.83], 'TickLabels', {'Empty', 'Occupied', 'Unscanned'});
    title('UAV Detection Results (Real-time)');
    xlabel('Row'); ylabel('Column');
    axis equal tight;
    
    %% Status Panel (text annotations)
    annotation('textbox', [0.02, 0.95, 0.3, 0.04], ...
               'String', 'Status: Initializing...', ...
               'EdgeColor', 'none', 'FontSize', 12, 'FontWeight', 'bold');
    
    drawnow;
    
    % Add environmental visualization
    visualizeEnvironment(fig, config, parkingArea);
    
    fprintf('  Visualization ready\n');
end

function drawParkingArea(ax, parkingArea, config)
    % Draw parking slots on the ground
    
    for row = 1:config.parkingRows
        for col = 1:config.parkingCols
            % Get slot position
            x = parkingArea.slotPositions(row, col, 1);
            y = parkingArea.slotPositions(row, col, 2);
            
            % Define slot rectangle
            slotX = [x - config.slotLength/2, x + config.slotLength/2, ...
                     x + config.slotLength/2, x - config.slotLength/2, ...
                     x - config.slotLength/2];
            slotY = [y - config.slotWidth/2, y - config.slotWidth/2, ...
                     y + config.slotWidth/2, y + config.slotWidth/2, ...
                     y - config.slotWidth/2];
            slotZ = zeros(size(slotX));
            
            % Color based on occupancy
            if parkingArea.occupancyMatrix(row, col)
                color = [0.8, 0.2, 0.2, 0.3]; % Red for occupied
            else
                color = [0.2, 0.8, 0.2, 0.3]; % Green for empty
            end
            
            % Draw slot
            fill3(slotX, slotY, slotZ, color(1:3), 'FaceAlpha', color(4), ...
                  'EdgeColor', [0.3, 0.3, 0.3], 'LineWidth', 0.5);
        end
    end
    
    % Add parking area boundary
    boundary = [0, 0, 0;
                parkingArea.dimensions(1), 0, 0;
                parkingArea.dimensions(1), parkingArea.dimensions(2), 0;
                0, parkingArea.dimensions(2), 0;
                0, 0, 0];
    plot3(boundary(:,1), boundary(:,2), boundary(:,3), ...
          'k-', 'LineWidth', 2);
end