# Julia: does the sky line up with the weather you log? Prints plain sentences.
using Statistics
rows = [split(l, ",") for l in eachline("out/work/world.csv")]
num(x) = isempty(strip(x)) ? nothing : tryparse(Float64, strip(x))
function column_pair(i, j)
    xs = Float64[]
    ys = Float64[]
    for r in rows
        length(r) >= max(i, j) || continue
        a = num(r[i])
        b = num(r[j])
        (a === nothing || b === nothing) && continue
        push!(xs, a)
        push!(ys, b)
    end
    return xs, ys
end
names = Dict(2 => "geomagnetic Kp", 3 => "temperature", 4 => "air pressure", 5 => "air quality")
for (i, j) in [(2, 3), (2, 4), (3, 4), (3, 5), (4, 5)]
    xs, ys = column_pair(i, j)
    length(xs) < 12 && continue
    (std(xs) == 0 || std(ys) == 0) && continue
    c = cor(xs, ys)
    strength = abs(c) < 0.3 ? "weak" : abs(c) < 0.6 ? "moderate" : "strong"
    println("Link: ", names[i], " and ", names[j], " move together in a ", strength, " way (", round(c, digits = 2), ")")
end
