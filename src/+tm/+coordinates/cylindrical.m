function components = cylindrical(xyz,u)
a = atan2(xyz(:,2),xyz(:,1));
components = [cos(a).*u(:,1)+sin(a).*u(:,2), ...
    -sin(a).*u(:,1)+cos(a).*u(:,2),u(:,3)];
end
