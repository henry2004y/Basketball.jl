# Launch a local live Bonito.jl dev server for interactive previewing
# Run via: julia --project=site site/serve.jl

include("routes.jl")

function serve_site(; host::AbstractString = "127.0.0.1", port::Int = 8080, block::Bool = true)
    routes = build_routes()
    server = Bonito.Server(host, port)
    for (path, app) in pairs(routes.routes)
        Bonito.route!(server, path => app)
    end
    @info "Basketball.jl Research Website running!" zh = "http://$host:$port/" en = "http://$host:$port/en"
    if block
        println("Press Ctrl+C to stop the server.")
        try
            wait(server)
        catch e
            e isa InterruptException || rethrow()
        finally
            close(server)
        end
    end
    return server
end

if abspath(PROGRAM_FILE) == @__FILE__
    serve_site()
end
