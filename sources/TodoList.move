module todo_addr::TodoList {
    use std::signer;
    use std::vector;
    use aptos_framework::account;
    use aptos_framework::event;

    /// Error codes
    const E_NOT_INITIALIZED: u64 = 1;
    const E_TASK_DOESNT_EXIST: u64 = 2;
    const E_TASK_IS_COMPLETED: u64 = 3;

    struct TodoList has key {
        tasks: vector<Task>,
        set_task_event: event::EventHandle<Task>,
        task_counter: u64
    }

    struct Task has store, drop, copy {
        task_id: u64,
        address: address,
        content: vector<u8>,
        completed: bool,
    }

    public fun create_list(account: &signer) {
        let todo_list = TodoList {
            tasks: vector::empty(),
            set_task_event: account::new_event_handle<Task>(account),
            task_counter: 0
        };
        move_to(account, todo_list);
    }

    public fun create_task(account: &signer, content: vector<u8>) acquires TodoList {
        let signer_address = signer::address_of(account);
        if (!exists<TodoList>(signer_address)) {
            create_list(account);
        };

        let todo_list = borrow_global_mut<TodoList>(signer_address);
        let counter = todo_list.task_counter + 1;

        let new_task = Task {
            task_id: counter,
            address: signer_address,
            content,
            completed: false,
        };

        vector::push_back(&mut todo_list.tasks, new_task);
        todo_list.task_counter = counter;
        event::emit_event<Task>(
            &mut borrow_global_mut<TodoList>(signer_address).set_task_event,
            new_task,
        );
    }

    public fun complete_task(account: &signer, task_id: u64) acquires TodoList {
        let signer_address = signer::address_of(account);
        assert!(exists<TodoList>(signer_address), E_NOT_INITIALIZED);
        let todo_list = borrow_global_mut<TodoList>(signer_address);
        let task_index = find_task(&todo_list.tasks, task_id);
        let task_record = vector::borrow_mut(&mut todo_list.tasks, task_index);
        assert!(!task_record.completed, E_TASK_IS_COMPLETED);
        task_record.completed = true;
    }

    fun find_task(tasks: &vector<Task>, task_id: u64): u64 {
        let i = 0;
        let len = vector::length(tasks);
        while (i < len) {
            let task_record = vector::borrow(tasks, i);
            if (task_record.task_id == task_id) {
                return i
            };
            i = i + 1;
        };
        abort E_TASK_DOESNT_EXIST
    }

    #[view]
    public fun get_tasks(account_addr: address): vector<Task> acquires TodoList {
        if (!exists<TodoList>(account_addr)) {
            return vector::empty()
        };

        let todo_list = borrow_global<TodoList>(account_addr);
        todo_list.tasks
    }

    #[view]
    public fun get_task_count(account_addr: address): u64 acquires TodoList {
        if (!exists<TodoList>(account_addr)) {
            return 0
        };

        let todo_list = borrow_global<TodoList>(account_addr);
        todo_list.task_counter
    }
}