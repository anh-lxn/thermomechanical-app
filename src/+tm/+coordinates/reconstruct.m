function xyz = reconstruct(r,k,scale)
xyz = r.xyz+scale*tm.coordinates.globalDisplacement(r,k);
end
