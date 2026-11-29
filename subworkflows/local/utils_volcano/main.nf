// Helper functions of the pipeline

/*
 * Nextflow silently accepts any --option on the command line, so check them against the
 * parameters declared in nextflow.config. Keep this list in sync with the params there.
 */
def checkParams() {
    def known = [
        'entry', 'batches_dir', 'results_2d_dir', 'grid_dir',
        'input', 'outdir', 'publish_dir_mode', 'periods', 'seed', 'account', 'timestamp',
        'python_module', 'venv',
        'cell_size', 'inv2d_n_iterations', 'inv2d_burnin_iterations', 'inv2d_n_chains',
        'inv2d_chains_per_task', 'inv2d_memory', 'inv2d_time',
        'inv1d_n_iterations', 'inv1d_burnin_iterations', 'inv1d_n_chains',
        'inv1d_block_lons', 'inv1d_block_lats', 'inv1d_parallel_points', 'inv1d_cpus_per_point',
        'inv1d_memory', 'inv1d_time',
    ] as Set
    def unknown = params.keySet().findAll { name -> !(name in known) }
    if (unknown) {
        def hints = unknown.collect { name ->
            // Nextflow turns --inv2d-n-chains into inv2dNChains
            def snake = name.replace('-', '_').replaceAll(/([A-Z])/) { _all, c -> '_' + c.toLowerCase() }
            snake in known ? "--${name} (did you mean --${snake}?)" : "--${name}"
        }
        error "unknown parameter(s): ${hints.join(', ')}\nknown parameters: ${known.sort().join(', ')}"
    }
}
